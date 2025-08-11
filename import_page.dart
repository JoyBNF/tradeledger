import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../services/csv_import_service.dart';
import '../ledger_service.dart';
import '../services/sync_service.dart';

class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _csv = CsvImportService();
  List<Map<String, String>> rows = [];
  String info = 'Pick a broker CSV with headers like: date, symbol, side, qty, price, brokerage, stt, gst, stamp, exchange, type, strategy(optional)';
  bool posting = false;

  Future<void> _pick() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv']);
    if (res == null || res.files.isEmpty) return;
    final file = res.files.single;
    final bytes = file.bytes ?? await file.xFile.readAsBytes();
    rows = _csv.parse(bytes);
    setState(() {});
  }

  DateTime _parseDate(String s) {
    final t = s.trim();
    final fmts = ['yyyy-MM-dd', 'dd/MM/yyyy', 'dd-MM-yyyy', 'dd-MMM-yyyy'];
    for (final f in fmts) {
      try { return DateFormat(f).parse(t); } catch (_) {}
    }
    try { return DateTime.parse(t); } catch (_) {}
    return DateTime.now();
  }

  Future<void> _postAll() async {
    if (rows.isEmpty) return;
    setState(() => posting = true);
    final svc = LedgerService();
    int posted = 0;
    for (final r in rows) {
      final side = (r['side'] ?? r['buysell'] ?? '').toLowerCase();
      final symbol = r['symbol'] ?? r['scrip'] ?? '';
      final exchange = r['exchange'] ?? 'NSE';
      final type = r['type'] ?? 'Equity';
      final qty = double.tryParse((r['qty'] ?? r['quantity'] ?? '0').replaceAll(',', '')) ?? 0;
      final price = double.tryParse((r['price'] ?? r['tradeprice'] ?? '0').replaceAll(',', '')) ?? 0;
      final brokerage = double.tryParse((r['brokerage'] ?? '0').replaceAll(',', '')) ?? 0;
      final stt = double.tryParse((r['stt'] ?? '0').replaceAll(',', '')) ?? 0;
      final gst = double.tryParse((r['gst'] ?? '0').replaceAll(',', '')) ?? 0;
      final stamp = double.tryParse((r['stamp'] ?? '0').replaceAll(',', '')) ?? 0;
      final dateStr = r['date'] ?? r['tradedate'] ?? '';
      final dt = dateStr.isEmpty ? DateTime.now() : _parseDate(dateStr);
      final strategy = (r['strategy'] ?? '').trim();
      final tags = strategy.isEmpty ? '' : 'strategy=' + strategy;

      if (symbol.isEmpty || qty <= 0 || price <= 0) continue;
      try {
        if (side.startsWith('b')) {
          await svc.postBuy(dt: dt, symbol: symbol, exchange: exchange, type: type, qty: qty, price: price, brokerage: brokerage, stt: stt, gst: gst, stamp: stamp, memo: 'CSV Import', tags: tags);
        } else if (side.startsWith('s')) {
          await svc.postSell(dt: dt, symbol: symbol, exchange: exchange, qty: qty, price: price, brokerage: brokerage, stt: stt, gst: gst, stamp: stamp, memo: 'CSV Import', tags: tags);
        } else {
          continue;
        }
        posted++;
      } catch (e) {
        // Keep going; show summary at the end.
      }
    }
    setState(() => posting = false);
    await SyncService().push();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Posted %d transactions.'.replace("%d", posted.toString()))));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            FilledButton.icon(onPressed: posting ? null : _pick, icon: const Icon(Icons.upload_file), label: const Text('Pick CSV')),
            const SizedBox(width: 12),
            Expanded(child: Text(info)),
          ]),
          const SizedBox(height: 16),
          if (rows.isNotEmpty)
            Expanded(
              child: Card(
                child: ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final s = (r['strategy'] ?? '').trim();
                    final tag = s.isEmpty ? '' : ' • strategy=' + s;
                    return ListTile(
                      dense: true,
                      title: Text('${r['symbol'] ?? ''}  •  ${r['side'] ?? ''}  •  ${r['qty'] ?? ''} @ ${r['price'] ?? ''}$tag'),
                      subtitle: Text('Fee: Brk ${r['brokerage'] ?? '0'}, STT ${r['stt'] ?? '0'}, GST ${r['gst'] ?? '0'}, Stamp ${r['stamp'] ?? '0'}  •  ${r['date'] ?? r['tradedate'] ?? ''}'),
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (rows.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(onPressed: posting ? null : _postAll, child: Text(posting ? 'Posting…' : 'Post All')),
            ),
        ],
      ),
    );
  }
}
