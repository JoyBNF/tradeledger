import 'package:flutter/material.dart';
import '../ledger_service.dart';

class AuditPage extends StatefulWidget {
  const AuditPage({super.key});

  @override
  State<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends State<AuditPage> {
  DateTime selected = DateTime(DateTime.now().year, DateTime.now().month, 1);
  Map<String, double> fees = const {'Brokerage': 0, 'STT': 0, 'GST': 0, 'Stamp': 0};

  Future<void> _calc() async {
    final svc = LedgerService();
    fees = await svc.monthEndAudit(year: selected.year, month: selected.month);
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _calc();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Month: ${selected.year}-${selected.month.toString().padLeft(2, '0')}'),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () async {
              final picked = await showDatePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDate: selected);
              if (picked != null) {
                setState(() => selected = DateTime(picked.year, picked.month, 1));
                await _calc();
              }
            }, child: const Text('Change')),
          ]),
          const SizedBox(height: 12),
          Card(child: ListTile(title: const Text('Brokerage'), trailing: Text((fees['Brokerage'] ?? 0).toStringAsFixed(2)))),
          Card(child: ListTile(title: const Text('STT'), trailing: Text((fees['STT'] ?? 0).toStringAsFixed(2)))),
          Card(child: ListTile(title: const Text('GST'), trailing: Text((fees['GST'] ?? 0).toStringAsFixed(2)))),
          Card(child: ListTile(title: const Text('Stamp'), trailing: Text((fees['Stamp'] ?? 0).toStringAsFixed(2)))),
        ],
      ),
    );
  }
}
