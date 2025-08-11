import 'package:flutter/material.dart';
import 'new_trade_page.dart';
import 'reports_page.dart';
import 'audit_page.dart';
import 'import_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const _HomeTab(),
      const ReportsPage(),
      const AuditPage(),
      const ImportPage(),
      const SettingsPage(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('TradeLedger')),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.verified_outlined), label: 'Audit'),
          NavigationDestination(icon: Icon(Icons.upload_file_outlined), label: 'Import'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
        onDestinationSelected: (i) => setState(() => _index = i),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewTradePage())),
        icon: const Icon(Icons.add),
        label: const Text('New Trade'),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Welcome to TradeLedger', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const Text('Add buys/sells, import broker CSVs, track P&L, run month-end audits.'),
            const SizedBox(height: 20),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReportsPage())),
              child: const Text('Go to Reports'),
            ),
          ],
        ),
      ),
    );
  }
}
