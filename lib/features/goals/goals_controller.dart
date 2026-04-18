import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/models/goal.dart';
import '../../shared/services/goals_store.dart';

final goalsControllerProvider =
    AsyncNotifierProvider<GoalsController, List<Goal>>(GoalsController.new);

class GoalsController extends AsyncNotifier<List<Goal>> {
  static const _uuid = Uuid();
  late final GoalsStore _store;

  @override
  Future<List<Goal>> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = GoalsStore(prefs);
    final list = _store.load();
    list.sort((a, b) => a.deadline.compareTo(b.deadline));
    return list;
  }

  Future<void> upsert(Goal goal) async {
    final current = state.valueOrNull ?? const [];
    final list = [...current];
    final i = list.indexWhere((g) => g.id == goal.id);
    if (i >= 0) {
      list[i] = goal;
    } else {
      if (list.length >= 5) return;
      list.add(goal);
    }
    list.sort((a, b) => a.deadline.compareTo(b.deadline));
    state = AsyncData(list);
    await _store.save(list);
  }

  Future<void> remove(String id) async {
    final current = state.valueOrNull ?? const [];
    final list = current.where((g) => g.id != id).toList();
    state = AsyncData(list);
    await _store.save(list);
  }

  Goal newGoal() {
    final now = DateTime.now();
    return Goal(
      id: _uuid.v4(),
      statement: '',
      deadline: DateTime(now.year, now.month, now.day).add(const Duration(days: 30)),
    );
  }
}

