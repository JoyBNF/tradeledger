class AccountType {
  static const asset = 'Asset';
  static const liability = 'Liability';
  static const equity = 'Equity';
  static const income = 'Income';
  static const expense = 'Expense';
}

class Account {
  final int? id;
  final String name;
  final String type;
  final String currency;
  Account({this.id, required this.name, required this.type, this.currency = 'INR'});

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'currency': currency,
      };
}

class Instrument {
  final int? id;
  final String symbol;
  final String exchange;
  final String type; // Equity/FNO/ETF/MF
  final int tickSize;
  Instrument({this.id, required this.symbol, required this.exchange, required this.type, this.tickSize = 1});

  Map<String, Object?> toMap() => {
        'id': id,
        'symbol': symbol,
        'exchange': exchange,
        'type': type,
        'tick_size': tickSize,
      };
}

class TransactionRow {
  final int? id;
  final DateTime datetime;
  final String memo;
  final String externalRef; // contract note id, etc
  final String tags; // comma separated for MVP
  TransactionRow({this.id, required this.datetime, required this.memo, this.externalRef = '', this.tags = ''});

  Map<String, Object?> toMap() => {
        'id': id,
        'datetime': datetime.toIso8601String(),
        'memo': memo,
        'external_ref': externalRef,
        'tags': tags,
      };
}

class SplitRow {
  final int? id;
  final int transactionId;
  final int accountId;
  final double amount; // Dr positive, Cr negative (sum = 0 per txn)
  final double? quantity; // for instruments
  final int? instrumentId;
  final int? lotId;
  SplitRow({this.id, required this.transactionId, required this.accountId, required this.amount, this.quantity, this.instrumentId, this.lotId});

  Map<String, Object?> toMap() => {
        'id': id,
        'transaction_id': transactionId,
        'account_id': accountId,
        'amount': amount,
        'quantity': quantity,
        'instrument_id': instrumentId,
        'lot_id': lotId,
      };
}

class Lot {
  final int? id;
  final int instrumentId;
  final double openQty;
  final double avgCost; // per unit
  final String status; // open/closed
  final DateTime openedAt;
  final DateTime? closedAt;
  Lot({this.id, required this.instrumentId, required this.openQty, required this.avgCost, required this.status, required this.openedAt, this.closedAt});

  Map<String, Object?> toMap() => {
        'id': id,
        'instrument_id': instrumentId,
        'open_qty': openQty,
        'avg_cost': avgCost,
        'status': status,
        'opened_at': openedAt.toIso8601String(),
        'closed_at': closedAt?.toIso8601String(),
      };
}

class PriceRow {
  final int? id;
  final int instrumentId;
  final DateTime date;
  final double close;
  PriceRow({this.id, required this.instrumentId, required this.date, required this.close});
  Map<String, Object?> toMap() => {
        'id': id,
        'instrument_id': instrumentId,
        'date': date.toIso8601String(),
        'close': close,
      };
}
