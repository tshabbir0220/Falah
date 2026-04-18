import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/routine_item.dart';

class RoutineStore {
  RoutineStore(this._prefs);
  final SharedPreferences _prefs;

  static const _key = 'routine_v1';

  List<RoutineItem> load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => RoutineItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(List<RoutineItem> items) async {
    final raw = jsonEncode(items.map((g) => g.toJson()).toList());
    await _prefs.setString(_key, raw);
  }
}

