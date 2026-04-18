import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_block.dart';
import 'day_key.dart';

class CalendarStore {
  CalendarStore(this._prefs);
  final SharedPreferences _prefs;

  static const _prefix = 'calendar_blocks_v1_';
  static const _recurringKey = 'calendar_recurring_v1';

  String _keyForDay(DateTime day) {
    return '$_prefix${dayKey(day)}';
  }

  List<CalendarBlock> loadDay(DateTime day) {
    final raw = _prefs.getString(_keyForDay(day));
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => CalendarBlock.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveDay(DateTime day, List<CalendarBlock> blocks) async {
    final key = _keyForDay(day);
    final raw = jsonEncode(blocks.map((b) => b.toJson()).toList());
    await _prefs.setString(key, raw);
  }

  List<CalendarBlock> loadRecurring() {
    final raw = _prefs.getString(_recurringKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => CalendarBlock.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRecurring(List<CalendarBlock> blocks) async {
    final raw = jsonEncode(blocks.map((b) => b.toJson()).toList());
    await _prefs.setString(_recurringKey, raw);
  }
}

