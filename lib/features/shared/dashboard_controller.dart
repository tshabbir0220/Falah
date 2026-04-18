import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/services/day_key.dart' as dk;

class RoutineProgressState {
  const RoutineProgressState({required this.dayKey, required this.doneIds});

  final String dayKey;
  final Set<String> doneIds;

  RoutineProgressState copyWith({String? dayKey, Set<String>? doneIds}) {
    return RoutineProgressState(
      dayKey: dayKey ?? this.dayKey,
      doneIds: doneIds ?? this.doneIds,
    );
  }
}

final routineProgressProvider =
    AsyncNotifierProvider<RoutineProgressController, RoutineProgressState>(
  RoutineProgressController.new,
);

class RoutineProgressController extends AsyncNotifier<RoutineProgressState> {
  static const _prefix = 'routine_progress_v1_';

  @override
  Future<RoutineProgressState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final key = dk.dayKey(DateTime.now());
    final raw = prefs.getString('$_prefix$key');
    final done = <String>{};
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final v in decoded) {
          if (v is String) done.add(v);
        }
      }
    }
    return RoutineProgressState(dayKey: key, doneIds: done);
  }

  Future<void> toggleDone(String routineItemId) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final next = {...current.doneIds};
    if (next.contains(routineItemId)) {
      next.remove(routineItemId);
    } else {
      next.add(routineItemId);
    }

    state = AsyncData(current.copyWith(doneIds: next));
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString('$_prefix${current.dayKey}', jsonEncode(next.toList()));
  }
}

