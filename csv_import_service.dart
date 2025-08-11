import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';

class CsvImportService {
  /// Parses a CSV with a header row into a list of maps.
  /// Header names are normalized to lowercase without spaces and special chars.
  List<Map<String, String>> parse(Uint8List bytes) {
    final raw = const Utf8Decoder().convert(bytes);
    final rows = const CsvToListConverter().convert(raw);
    if (rows.isEmpty) return [];
    final headers = rows.first
        .map((e) => e.toString().trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''))
        .toList();
    return rows
        .skip(1)
        .where((r) => r.isNotEmpty)
        .map((r) {
          final m = <String, String>{};
          for (var i = 0; i < headers.length && i < r.length; i++) {
            m[headers[i]] = r[i]?.toString() ?? '';
          }
          return m;
        })
        .toList();
  }
}
