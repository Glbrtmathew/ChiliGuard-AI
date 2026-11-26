import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/prediction_result.dart';
import '../config/app_config.dart';

String formatDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class HistoryItem {
  final String id;
  final String imagePath;
  final DateTime createdAt;
  final PredictionResult result;

  HistoryItem({
    required this.id,
    required this.imagePath,
    required this.createdAt,
    required this.result,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'image_path': imagePath,
        'created_at': createdAt.toIso8601String(),
        'result': result.toJson(),
      };

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
        id: j['id'].toString(),
        imagePath: j['image_path'].toString(),
        createdAt: DateTime.parse(j['created_at'].toString()),
        result: PredictionResult.fromJson(Map<String, dynamic>.from(j['result'])),
      );
}

class HistoryService {
  HistoryService._();
  static final HistoryService instance = HistoryService._();

  static const _key = 'scan_history_v1';
  final ValueNotifier<List<HistoryItem>> items = ValueNotifier<List<HistoryItem>>([]);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final list = <HistoryItem>[];
    for (final s in raw) {
      try {
        list.add(HistoryItem.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    items.value = list;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      items.value.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  /// Menyalin gambar ke penyimpanan permanen lalu menyimpan hasil ke riwayat.
  Future<HistoryItem> saveScan(File image, PredictionResult result) async {
    final dir = await getApplicationDocumentsDirectory();
    final scansDir = Directory(p.join(dir.path, 'scans'));
    if (!await scansDir.exists()) await scansDir.create(recursive: true);

    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final saved = await image.copy(p.join(scansDir.path, '$id.jpg'));

    final item = HistoryItem(
      id: id,
      imagePath: saved.path,
      createdAt: DateTime.now(),
      result: result,
    );

    final list = [item, ...items.value];
    while (list.length > AppConfig.maxHistoryItems) {
      final removed = list.removeLast();
      _deleteFile(removed.imagePath);
    }
    items.value = list;
    await _persist();
    return item;
  }

  Future<void> remove(String id) async {
    final target = items.value.where((e) => e.id == id).toList();
    for (final t in target) {
      _deleteFile(t.imagePath);
    }
    items.value = items.value.where((e) => e.id != id).toList();
    await _persist();
  }

  Future<void> clear() async {
    for (final t in items.value) {
      _deleteFile(t.imagePath);
    }
    items.value = [];
    await _persist();
  }

  void _deleteFile(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}
