import 'db.dart';
import 'models.dart';
import 'package:intl/intl.dart';

enum Costing { fifo, lifo }

class LedgerService {
  final _db = AppDb.instance.db;
  final Costing costing;
  LedgerService({this.costing = Costing.fifo});

  Future<int> ensureInstrument(String symbol, String exchange, String type) async {
    final rows = await _db.query('instruments', where: 'symbol = ? AND exchange = ?', whereArgs: [symbol, exchange]);
    if (rows.isNotEmpty) return rows.first['id'] as int;
    final id = await _db.insert('instruments', Instrument(symbol: symbol, exchange: exchange, type: type, tickSize: 1).toMap());
    await AppDb.instance.enqueue('instruments', {'id': id, 'symbol': symbol, 'exchange': exchange, 'type': type, 'tick_size': 1});
    return id;
  }

  Future<void> postBuy({required DateTime dt, required String symbol, required String exchange, required String type, required double qty, required double price, double brokerage = 0, double stt = 0, double gst = 0, double stamp = 0, String memo = 'Buy', String tags = ''}) async {
    final tId = await _db.insert('transactions', TransactionRow(datetime: dt, memo: memo, tags: tags).toMap());
    await AppDb.instance.enqueue('transactions', {'id': tId, 'datetime': dt.toIso8601String(), 'memo': memo, 'external_ref': '', 'tags': tags});
    final instrId = await ensureInstrument(symbol, exchange, type);

    final inventoryId = await AppDb.instance.accountIdByName('Assets:Trading Inventory');
    final bankId = await AppDb.instance.accountIdByName('Assets:Bank');
    final brokerageId = await AppDb.instance.accountIdByName('Expenses:Brokerage');
    final sttId = await AppDb.instance.accountIdByName('Expenses:Taxes:STT');
    final gstId = await AppDb.instance.accountIdByName('Expenses:Taxes:GST');
    final stampId = await AppDb.instance.accountIdByName('Expenses:Taxes:Stamp');

    final gross = qty * price;
    final total = gross + brokerage + stt + gst + stamp;

    final s1 = await _db.insert('splits', SplitRow(transactionId: tId, accountId: inventoryId, amount: gross, quantity: qty, instrumentId: instrId).toMap());
    await AppDb.instance.enqueue('splits', {'id': s1, 'transaction_id': tId, 'account_id': inventoryId, 'amount': gross, 'quantity': qty, 'instrument_id': instrId});
    if (brokerage > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: brokerageId, amount: brokerage).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': brokerageId, 'amount': brokerage}); }
    if (stt > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: sttId, amount: stt).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': sttId, 'amount': stt}); }
    if (gst > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: gstId, amount: gst).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': gstId, 'amount': gst}); }
    if (stamp > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: stampId, amount: stamp).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': stampId, 'amount': stamp}); }
    final sb = await _db.insert('splits', SplitRow(transactionId: tId, accountId: bankId, amount: -total).toMap());
    await AppDb.instance.enqueue('splits', {'id': sb, 'transaction_id': tId, 'account_id': bankId, 'amount': -total});

    final lotId = await _db.insert('lots', Lot(instrumentId: instrId, openQty: qty, avgCost: price, status: 'open', openedAt: dt).toMap());
    await AppDb.instance.enqueue('lots', {'id': lotId, 'instrument_id': instrId, 'open_qty': qty, 'avg_cost': price, 'status': 'open', 'opened_at': dt.toIso8601String()});
  }

  Future<void> postSell({required DateTime dt, required String symbol, required String exchange, required double qty, required double price, double brokerage = 0, double stt = 0, double gst = 0, double stamp = 0, String memo = 'Sell', String tags = ''}) async {
    final tId = await _db.insert('transactions', TransactionRow(datetime: dt, memo: memo, tags: tags).toMap());
    await AppDb.instance.enqueue('transactions', {'id': tId, 'datetime': dt.toIso8601String(), 'memo': memo, 'external_ref': '', 'tags': tags});
    final rows = await _db.query('instruments', where: 'symbol = ? AND exchange = ?', whereArgs: [symbol, exchange], limit: 1);
    if (rows.isEmpty) throw Exception('Unknown instrument. Buy first.');
    final instrId = rows.first['id'] as int;

    final inventoryId = await AppDb.instance.accountIdByName('Assets:Trading Inventory');
    final bankId = await AppDb.instance.accountIdByName('Assets:Bank');
    final pnlId = await AppDb.instance.accountIdByName('Income:Realized P&L');
    final brokerageId = await AppDb.instance.accountIdByName('Expenses:Brokerage');
    final sttId = await AppDb.instance.accountIdByName('Expenses:Taxes:STT');
    final gstId = await AppDb.instance.accountIdByName('Expenses:Taxes:GST');
    final stampId = await AppDb.instance.accountIdByName('Expenses:Taxes:Stamp');

    final order = costing == Costing.fifo ? 'opened_at ASC' : 'opened_at DESC';
    final openLots = await _db.query('lots', where: 'instrument_id = ? AND status = ?', whereArgs: [instrId, 'open'], orderBy: order);
    if (openLots.isEmpty) throw Exception('No open lot to sell.');

    double remaining = qty;
    double totalCost = 0;

    for (final l in openLots) {
      if (remaining <= 0) break;
      final lotId = l['id'] as int;
      final oq = (l['open_qty'] as num).toDouble();
      final ac = (l['avg_cost'] as num).toDouble();
      final take = remaining <= oq ? remaining : oq;

      final sInv = await _db.insert('splits', SplitRow(transactionId: tId, accountId: inventoryId, amount: -(take * ac), quantity: -take, instrumentId: instrId, lotId: lotId).toMap());
      await AppDb.instance.enqueue('splits', {'id': sInv, 'transaction_id': tId, 'account_id': inventoryId, 'amount': -(take * ac), 'quantity': -take, 'instrument_id': instrId, 'lot_id': lotId});

      totalCost += take * ac;
      final newQty = oq - take;
      if (newQty == 0) {
        await _db.update('lots', {'open_qty': 0, 'status': 'closed', 'closed_at': dt.toIso8601String()}, where: 'id = ?', whereArgs: [lotId]);
        await AppDb.instance.enqueue('lots', {'id': lotId, 'open_qty': 0, 'status': 'closed', 'closed_at': dt.toIso8601String()}, op: 'update');
      } else {
        await _db.update('lots', {'open_qty': newQty}, where: 'id = ?', whereArgs: [lotId]);
        await AppDb.instance.enqueue('lots', {'id': lotId, 'open_qty': newQty}, op: 'update');
      }
      remaining -= take;
    }

    if (remaining > 0) {
      throw Exception('Selling more than available across lots.');
    }

    final grossProceeds = qty * price;
    final netCash = grossProceeds - brokerage - stt - gst - stamp;
    final pnl = grossProceeds - totalCost - brokerage - stt - gst - stamp;

    final sBank = await _db.insert('splits', SplitRow(transactionId: tId, accountId: bankId, amount: netCash).toMap());
    await AppDb.instance.enqueue('splits', {'id': sBank, 'transaction_id': tId, 'account_id': bankId, 'amount': netCash});
    final sPnl = await _db.insert('splits', SplitRow(transactionId: tId, accountId: pnlId, amount: pnl).toMap());
    await AppDb.instance.enqueue('splits', {'id': sPnl, 'transaction_id': tId, 'account_id': pnlId, 'amount': pnl});
    if (brokerage > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: brokerageId, amount: brokerage).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': brokerageId, 'amount': brokerage}); }
    if (stt > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: sttId, amount: stt).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': sttId, 'amount': stt}); }
    if (gst > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: gstId, amount: gst).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': gstId, 'amount': gst}); }
    if (stamp > 0) { final id = await _db.insert('splits', SplitRow(transactionId: tId, accountId: stampId, amount: stamp).toMap()); await AppDb.instance.enqueue('splits', {'id': id, 'transaction_id': tId, 'account_id': stampId, 'amount': stamp}); }
  }

  Future<Map<String, double>> monthEndAudit({required int year, required int month}) async {
    final from = DateTime(year, month, 1);
    final to = DateTime(year, month + 1, 1);
    final fees = <String, double>{'Brokerage': 0, 'STT': 0, 'GST': 0, 'Stamp': 0};
    final res = await _db.rawQuery('''
      SELECT a.name as account, SUM(s.amount) as total
      FROM splits s
      JOIN accounts a ON a.id = s.account_id
      JOIN transactions t ON t.id = s.transaction_id
      WHERE a.name IN ('Expenses:Brokerage','Expenses:Taxes:STT','Expenses:Taxes:GST','Expenses:Taxes:Stamp')
        AND t.datetime >= ? AND t.datetime < ?
      GROUP BY a.name
    ''', [from.toIso8601String(), to.toIso8601String()]);
    for (final r in res) {
      final acc = r['account'] as String;
      final total = (r['total'] as num?)?.toDouble() ?? 0;
      if (acc.endsWith('Brokerage')) fees['Brokerage'] = total;
      if (acc.endsWith('STT')) fees['STT'] = total;
      if (acc.endsWith('GST')) fees['GST'] = total;
      if (acc.endsWith('Stamp')) fees['Stamp'] = total;
    }
    return fees;
  }

  Future<double> realizedPnl(DateTime from, DateTime to, {String? instrument}) async {
    final where = StringBuffer('a.name = ? AND t.datetime >= ? AND t.datetime < ?');
    final args = <Object?>['Income:Realized P&L', from.toIso8601String(), to.toIso8601String()];
    if (instrument != null) {
      where.write(' AND s.instrument_id IN (SELECT id FROM instruments WHERE symbol = ?)');
      args.add(instrument);
    }
    final res = await _db.rawQuery('''
      SELECT SUM(s.amount) as total
      FROM splits s
      JOIN accounts a ON a.id = s.account_id
      JOIN transactions t ON t.id = s.transaction_id
      WHERE ${where.toString()}
    ''', args);
    return (res.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> unrealizedPnl({String? instrument}) async {
    final lots = await _db.query('lots', where: 'status = ?', whereArgs: ['open']);
    double total = 0;
    for (final l in lots) {
      final instrId = l['instrument_id'] as int;
      if (instrument != null) {
        final rows = await _db.query('instruments', where: 'id = ? AND symbol = ?', whereArgs: [instrId, instrument]);
        if (rows.isEmpty) continue;
      }
      final qty = (l['open_qty'] as num).toDouble();
      final avg = (l['avg_cost'] as num).toDouble();
      final pxRow = await _db.query('prices', where: 'instrument_id = ?', whereArgs: [instrId], orderBy: 'date DESC', limit: 1);
      if (pxRow.isEmpty) continue;
      final last = (pxRow.first['close'] as num).toDouble();
      total += (last - avg) * qty;
    }
    return total;
  }

  // ---------- Grouped P&L ----------
  Future<List<Map<String, Object?>>> realizedPnlByInstrument(DateTime from, DateTime to) async {
    final res = await _db.rawQuery('''
      SELECT i.symbol AS k, SUM(p.amount) AS v
      FROM splits p
      JOIN accounts a ON a.id = p.account_id
      JOIN transactions t ON t.id = p.transaction_id
      JOIN splits inv ON inv.transaction_id = p.transaction_id AND inv.instrument_id IS NOT NULL
      JOIN instruments i ON i.id = inv.instrument_id
      WHERE a.name = 'Income:Realized P&L' AND t.datetime >= ? AND t.datetime < ?
      GROUP BY i.symbol
      ORDER BY i.symbol
    ''', [from.toIso8601String(), to.toIso8601String()]);
    return res;
  }

  Future<List<Map<String, Object?>>> realizedPnlByMonth(DateTime from, DateTime to) async {
    final res = await _db.rawQuery('''
      SELECT strftime('%Y-%m', t.datetime) AS k, SUM(s.amount) AS v
      FROM splits s
      JOIN accounts a ON a.id = s.account_id
      JOIN transactions t ON t.id = s.transaction_id
      WHERE a.name = 'Income:Realized P&L' AND t.datetime >= ? AND t.datetime < ?
      GROUP BY strftime('%Y-%m', t.datetime)
      ORDER BY k
    ''', [from.toIso8601String(), to.toIso8601String()]);
    return res;
  }

  Future<List<Map<String, Object?>>> realizedPnlByStrategy(DateTime from, DateTime to) async {
    final res = await _db.rawQuery('''
      SELECT NULLIF(TRIM(t.tags), '') AS k, SUM(s.amount) AS v
      FROM splits s
      JOIN accounts a ON a.id = s.account_id
      JOIN transactions t ON t.id = s.transaction_id
      WHERE a.name = 'Income:Realized P&L' AND t.datetime >= ? AND t.datetime < ?
      GROUP BY k
      ORDER BY v DESC
    ''', [from.toIso8601String(), to.toIso8601String()]);
    return res.map((e) => {'k': (e['k'] ?? '—'), 'v': e['v']}).toList();
  }
}
