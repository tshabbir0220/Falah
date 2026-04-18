import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/dhikr_session.dart';
import 'day_key.dart';

class DhikrStore {
  DhikrStore(this._prefs);
  final SharedPreferences _prefs;

  static const _currentKey = 'dhikr_current_v1';
  static const _historyPrefix = 'dhikr_history_v1_';

  Map<String, dynamic>? loadCurrent() {
    final raw = _prefs.getString(_currentKey);
    if (raw == null || raw.isEmpty) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> saveCurrent(Map<String, dynamic> json) async {
    await _prefs.setString(_currentKey, jsonEncode(json));
  }

  Future<void> clearCurrent() async {
    await _prefs.remove(_currentKey);
  }

  List<DhikrSession> loadHistory(DateTime day) {
    final raw = _prefs.getString('$_historyPrefix${dayKey(day)}');
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => DhikrSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHistory(DateTime day, List<DhikrSession> sessions) async {
    final raw = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await _prefs.setString('$_historyPrefix${dayKey(day)}', raw);
  }
}

