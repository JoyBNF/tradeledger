import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../db.dart';

class SyncService {
  Future<Map<String, String>> _creds() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString('supabase_url') ?? '';
    final key = prefs.getString('supabase_key') ?? '';
    final user = prefs.getString('supabase_user') ?? '';
    return {'url': url, 'key': key, 'user': user};
  }

  Future<bool> isConfigured() async {
    final c = await _creds();
    return c['url']!.isNotEmpty && c['key']!.isNotEmpty && c['user']!.isNotEmpty;
  }

  Future<void> push() async {
    if (!await isConfigured()) return;
    final c = await _creds();
    final base = c['url']!;
    final key = c['key']!;
    final user = c['user']!;
    final headers = {
      'apikey': key,
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
      'Prefer': 'resolution=merge-duplicates'
    };

    final db = AppDb.instance;
    final queue = await db.pendingQueue();
    for (final row in queue) {
      final id = row['id'] as int;
      final table = row['table_name'] as String;
      final op = row['op'] as String;
      final payload = jsonDecode(row['payload'] as String) as Map<String, dynamic>;
      payload['user_id'] = user; // RLS column expected in Supabase

      final uri = Uri.parse('$base/rest/v1/$table');
      http.Response resp;
      if (op == 'insert') {
        resp = await http.post(uri, headers: headers, body: jsonEncode([payload]));
      } else {
        resp = await http.patch(Uri.parse('$base/rest/v1/$table?id=eq.${payload['id']}'), headers: headers, body: jsonEncode(payload));
      }
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        await db.markSynced(id);
      } else {
        break; // stop on first error
      }
    }
  }
}
