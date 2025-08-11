import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/sync_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final url = TextEditingController();
  final key = TextEditingController();
  final user = TextEditingController();
  bool configured = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    url.text = prefs.getString('supabase_url') ?? '';
    key.text = prefs.getString('supabase_key') ?? '';
    user.text = prefs.getString('supabase_user') ?? '';
    configured = await SyncService().isConfigured();
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('supabase_url', url.text.trim());
    await prefs.setString('supabase_key', key.text.trim());
    await prefs.setString('supabase_user', user.text.trim());
    configured = await SyncService().isConfigured();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved.')));
  }

  Future<void> _pushNow() async {
    await SyncService().push();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sync attempted.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(children: [
        const Text('Supabase Sync', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(controller: url, decoration: const InputDecoration(labelText: 'Supabase URL (https://YOUR-PROJECT.supabase.co)')),
        TextField(controller: key, decoration: const InputDecoration(labelText: 'Supabase anon key'), obscureText: true),
        TextField(controller: user, decoration: const InputDecoration(labelText: 'User ID for RLS (auth.uid or static)')),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton(onPressed: _save, child: const Text('Save')),
          const SizedBox(width: 12),
          FilledButton.tonal(onPressed: configured ? _pushNow : null, child: const Text('Push Now')),
        ]),
        const SizedBox(height: 12),
        const Text('Setup notes:\n• Create tables in Supabase named instruments, transactions, splits, lots, prices, each with a text column `user_id`.\n• Enable Row Level Security and a policy that allows the current user to access rows where `user_id = auth.uid()` (or your static test ID).\n• This client uses REST (/rest/v1) with the anon key; for production you should use proper auth.'),
      ]),
    );
  }
}
