import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/download_history_item.dart';

class HistoryService {
  static const String _storageKey = 'toksave_download_history_v1';
  static const int _maxItems = 30;

  Future<List<DownloadHistoryItem>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(DownloadHistoryItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<DownloadHistoryItem>> addItem(DownloadHistoryItem item) async {
    final current = await loadHistory();
    final updated = [item, ...current].take(_maxItems).toList();
    await _saveList(updated);
    return updated;
  }

  Future<List<DownloadHistoryItem>> removeItem(String id) async {
    final current = await loadHistory();
    final updated = current.where((item) => item.id != id).toList();
    await _saveList(updated);
    return updated;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<void> _saveList(List<DownloadHistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}
