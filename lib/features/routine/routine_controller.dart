import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/models/routine_item.dart';
import '../../shared/services/routine_store.dart';

final routineControllerProvider =
    AsyncNotifierProvider<RoutineController, List<RoutineItem>>(
  RoutineController.new,
);

class RoutineController extends AsyncNotifier<List<RoutineItem>> {
  static const _uuid = Uuid();
  late final RoutineStore _store;

  @override
  Future<List<RoutineItem>> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = RoutineStore(prefs);
    final stored = _store.load();
    if (stored.length == 4) return stored;

    final defaults = [
      RoutineItem(id: _uuid.v4(), title: 'Tahajjud (optional)'),
      RoutineItem(id: _uuid.v4(), title: 'Fajr'),
      RoutineItem(id: _uuid.v4(), title: 'Quran'),
      RoutineItem(id: _uuid.v4(), title: 'Breakfast'),
    ];
    await _store.save(defaults);
    return defaults;
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final current = state.valueOrNull;
    if (current == null || current.length != 4) return;
    final list = [...current];
    if (newIndex > oldIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    state = AsyncData(list);
    await _store.save(list);
  }

  Future<void> updateTitle(String id, String title) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final list = current
        .map((i) => i.id == id ? i.copyWith(title: title.trim()) : i)
        .toList();
    state = AsyncData(list);
    await _store.save(list);
  }

  Future<void> replaceAt(int index, RoutineItem item) async {
    final current = state.valueOrNull;
    if (current == null || index < 0 || index >= current.length) return;
    final list = [...current];
    list[index] = item;
    state = AsyncData(list);
    await _store.save(list);
  }
}

