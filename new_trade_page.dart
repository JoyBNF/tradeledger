import 'package:flutter/material.dart';
import '../ledger_service.dart';

class NewTradePage extends StatefulWidget {
  const NewTradePage({super.key});

  @override
  State<NewTradePage> createState() => _NewTradePageState();
}

class _NewTradePageState extends State<NewTradePage> {
  final _formKey = GlobalKey<FormState>();
  String side = 'Buy';
  String symbol = '';
  String exchange = 'NSE';
  String type = 'Equity';
  double qty = 0;
  double price = 0;
  double brokerage = 0, stt = 0, gst = 0, stamp = 0;
  String tags = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Trade')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField(
              value: side,
              items: const [DropdownMenuItem(value: 'Buy', child: Text('Buy')), DropdownMenuItem(value: 'Sell', child: Text('Sell'))],
              onChanged: (v) => setState(() => side = v as String),
              decoration: const InputDecoration(labelText: 'Side'),
            ),
            TextFormField(decoration: const InputDecoration(labelText: 'Symbol'), onChanged: (v) => symbol = v),
            TextFormField(decoration: const InputDecoration(labelText: 'Exchange'), initialValue: 'NSE', onChanged: (v) => exchange = v),
            TextFormField(decoration: const InputDecoration(labelText: 'Type'), initialValue: 'Equity', onChanged: (v) => type = v),
            TextFormField(decoration: const InputDecoration(labelText: 'Quantity'), keyboardType: TextInputType.number, onChanged: (v) => qty = double.tryParse(v) ?? 0),
            TextFormField(decoration: const InputDecoration(labelText: 'Price'), keyboardType: TextInputType.number, onChanged: (v) => price = double.tryParse(v) ?? 0),
            const SizedBox(height: 12),
            const Text('Fees & Taxes'),
            Row(children: [
              Expanded(child: TextFormField(decoration: const InputDecoration(labelText: 'Brokerage'), keyboardType: TextInputType.number, onChanged: (v) => brokerage = double.tryParse(v) ?? 0)),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(decoration: const InputDecoration(labelText: 'STT'), keyboardType: TextInputType.number, onChanged: (v) => stt = double.tryParse(v) ?? 0)),
            ]),
            Row(children: [
              Expanded(child: TextFormField(decoration: const InputDecoration(labelText: 'GST'), keyboardType: TextInputType.number, onChanged: (v) => gst = double.tryParse(v) ?? 0)),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(decoration: const InputDecoration(labelText: 'Stamp'), keyboardType: TextInputType.number, onChanged: (v) => stamp = double.tryParse(v) ?? 0)),
            ]),
            const SizedBox(height: 12),
            TextFormField(decoration: const InputDecoration(labelText: 'Tags (e.g., strategy=ORB, notes)'), onChanged: (v) => tags = v),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                if (symbol.isEmpty || qty <= 0 || price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fill symbol, qty, price.')));
                  return;
                }
                final svc = LedgerService();
                if (side == 'Buy') {
                  await svc.postBuy(dt: DateTime.now(), symbol: symbol, exchange: exchange, type: type, qty: qty, price: price, brokerage: brokerage, stt: stt, gst: gst, stamp: stamp, tags: tags);
                } else {
                  await svc.postSell(dt: DateTime.now(), symbol: symbol, exchange: exchange, qty: qty, price: price, brokerage: brokerage, stt: stt, gst: gst, stamp: stamp);
                }
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Post'),
            )
          ],
        ),
      ),
    );
  }
}
