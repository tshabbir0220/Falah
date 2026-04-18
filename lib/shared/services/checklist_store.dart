import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/checklist.dart';
import '../models/checklist_item.dart';

class ChecklistStore {
  ChecklistStore(this._prefs);
  final SharedPreferences _prefs;

  static const _checklistsKey = 'checklists_v1';
  static const _itemsPrefix = 'checklist_items_v1_';

  List<Checklist> loadChecklists() {
    final raw = _prefs.getString(_checklistsKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Checklist.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveChecklists(List<Checklist> checklists) async {
    final raw = jsonEncode(checklists.map((c) => c.toJson()).toList());
    await _prefs.setString(_checklistsKey, raw);
  }

  String _itemsKey(String checklistId) => '$_itemsPrefix$checklistId';

  List<ChecklistItem> loadItems(String checklistId) {
    final raw = _prefs.getString(_itemsKey(checklistId));
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveItems(String checklistId, List<ChecklistItem> items) async {
    final raw = jsonEncode(items.map((i) => i.toJson()).toList());
    await _prefs.setString(_itemsKey(checklistId), raw);
  }

  Future<void> deleteChecklistItems(String checklistId) async {
    await _prefs.remove(_itemsKey(checklistId));
  }
}

