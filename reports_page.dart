import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../ledger_service.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> with SingleTickerProviderStateMixin {
  late final TabController _tab;
  DateTimeRange? range;
  double realized = 0;
  double unrealized = 0;
  List<Map<String, Object?>> byInstrument = [];
  List<Map<String, Object?>> byMonth = [];
  List<Map<String, Object?>> byStrategy = [];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    final now = DateTime.now();
    range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: DateTime(now.year, now.month + 1, 1));
    _calc();
  }

  Future<void> _calc() async {
    final svc = LedgerService();
    realized = await svc.realizedPnl(range!.start, range!.end);
    unrealized = await svc.unrealizedPnl();
    byInstrument = await svc.realizedPnlByInstrument(range!.start, range!.end);
    byMonth = await svc.realizedPnlByMonth(range!.start, range!.end);
    byStrategy = await svc.realizedPnlByStrategy(range!.start, range!.end);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('yMMMd');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            Text('Range: ${df.format(range!.start)} → ${df.format(range!.end.subtract(const Duration(days: 1)))}'),
            const SizedBox(width: 12),
            OutlinedButton(onPressed: () async {
              final picked = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: range);
              if (picked != null) {
                setState(() => range = picked);
                await _calc();
              }
            }, child: const Text('Change')),
          ]),
        ),
        const SizedBox(height: 8),
        TabBar(controller: _tab, tabs: const [
          Tab(text: 'Summary'),
          Tab(text: 'By Instrument'),
          Tab(text: 'By Month'),
          Tab(text: 'By Strategy'),
        ]),
        Expanded(
          child: TabBarView(controller: _tab, children: [
            _summary(),
            _table(byInstrument, columns: const ['Instrument', 'Realized P&L']),
            _table(byMonth, columns: const ['Month', 'Realized P&L']),
            _table(byStrategy, columns: const ['Strategy', 'Realized P&L']),
          ]),
        ),
      ],
    );
  }

  Widget _summary() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(child: ListTile(title: const Text('Realized P&L'), subtitle: const Text('Within range'), trailing: Text(realized.toStringAsFixed(2)))) ,
          const SizedBox(height: 8),
          Card(child: ListTile(title: const Text('Unrealized P&L'), subtitle: const Text('Open lots MTM'), trailing: Text(unrealized.toStringAsFixed(2)))),
        ],
      ),
    );
  }

  Widget _table(List<Map<String, Object?>> rows, {required List<String> columns}) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: DataTable(
            columns: columns.map((c) => DataColumn(label: Text(c))).toList(),
            rows: rows.map((r) {
              return DataRow(cells: [
                DataCell(Text(r['k'].toString())),
                DataCell(Text((r['v'] as num).toStringAsFixed(2))),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }
}
