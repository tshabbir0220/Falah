import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal.dart';

class GoalsStore {
  GoalsStore(this._prefs);
  final SharedPreferences _prefs;

  static const _key = 'goals_v1';

  List<Goal> load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Goal.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> save(List<Goal> goals) async {
    final raw = jsonEncode(goals.map((g) => g.toJson()).toList());
    await _prefs.setString(_key, raw);
  }
}

