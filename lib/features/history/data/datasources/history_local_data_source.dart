import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/history_entry.dart';
import '../models/history_entry_model.dart';

abstract interface class HistoryLocalDataSource {
  Future<List<HistoryEntry>> read();
  Future<void> write(List<HistoryEntry> entries);
}

class HistoryLocalDataSourceImpl implements HistoryLocalDataSource {
  HistoryLocalDataSourceImpl(this._prefs);
  final SharedPreferences _prefs;

  static const _key = 'history.entries';
  static const maxEntries = 500;

  @override
  Future<List<HistoryEntry>> read() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(HistoryEntryModel.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> write(List<HistoryEntry> entries) async {
    final trimmed = entries.take(maxEntries).map(HistoryEntryModel.toJson).toList();
    final ok = await _prefs.setString(_key, jsonEncode(trimmed));
    if (!ok) throw const StorageException('Không lưu được lịch sử');
  }
}
