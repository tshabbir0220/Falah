import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/models/dhikr_session.dart';
import '../../shared/services/dhikr_store.dart';
import '../../shared/services/day_key.dart' as dk;

class DhikrPreset {
  const DhikrPreset({required this.title, required this.target});
  final String title;
  final int target;
}

class DhikrState {
  const DhikrState({
    required this.day,
    required this.title,
    required this.count,
    required this.target,
    required this.startedAt,
    required this.history,
    required this.presets,
  });

  final DateTime day;
  final String title;
  final int count;
  final int? target;
  final DateTime startedAt;
  final List<DhikrSession> history;
  final List<DhikrPreset> presets;

  DhikrState copyWith({
    DateTime? day,
    String? title,
    int? count,
    int? target,
    bool clearTarget = false,
    DateTime? startedAt,
    List<DhikrSession>? history,
    List<DhikrPreset>? presets,
  }) {
    return DhikrState(
      day: day ?? this.day,
      title: title ?? this.title,
      count: count ?? this.count,
      target: clearTarget ? null : (target ?? this.target),
      startedAt: startedAt ?? this.startedAt,
      history: history ?? this.history,
      presets: presets ?? this.presets,
    );
  }
}

final dhikrControllerProvider =
    AsyncNotifierProvider<DhikrController, DhikrState>(DhikrController.new);

class DhikrController extends AsyncNotifier<DhikrState> {
  static const _uuid = Uuid();
  late final DhikrStore _store;

  DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  @override
  Future<DhikrState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = DhikrStore(prefs);
    final day = _dayOnly(DateTime.now());
    final presets = await _loadPresets();

    final current = _store.loadCurrent();
    if (current != null && (current['dayKey'] as String?) == dk.dayKey(day)) {
      final title = current['title'] as String? ?? 'Dhikr';
      final count = current['count'] as int? ?? 0;
      final target = current['target'] as int?;
      final startedAt = DateTime.tryParse(current['startedAt'] as String? ?? '') ?? DateTime.now();
      return DhikrState(
        day: day,
        title: title,
        count: count,
        target: target,
        startedAt: startedAt,
        history: _store.loadHistory(day),
        presets: presets,
      );
    }

    await _store.clearCurrent();
    return DhikrState(
      day: day,
      title: presets.isEmpty ? 'Dhikr' : presets.first.title,
      count: 0,
      target: presets.isEmpty ? null : presets.first.target,
      startedAt: DateTime.now(),
      history: _store.loadHistory(day),
      presets: presets,
    );
  }

  Future<List<DhikrPreset>> _loadPresets() async {
    final raw = await rootBundle.loadString('assets/dhikr_presets.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final presets = (decoded['presets'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((p) => DhikrPreset(title: p['title'] as String, target: p['target'] as int))
        .toList();
    return presets;
  }

  Future<void> setPreset(DhikrPreset p) async {
    final s = state.valueOrNull;
    if (s == null) return;
    final next = s.copyWith(title: p.title, count: 0, target: p.target, startedAt: DateTime.now());
    state = AsyncData(next);
    await _persistCurrent(next);
  }

  Future<void> setCustomTitle(String title) async {
    final s = state.valueOrNull;
    if (s == null) return;
    final next = s.copyWith(title: title.trim(), count: 0, clearTarget: true, startedAt: DateTime.now());
    state = AsyncData(next);
    await _persistCurrent(next);
  }

  Future<void> increment() async {
    final s = state.valueOrNull;
    if (s == null) return;
    final next = s.copyWith(count: s.count + 1);
    state = AsyncData(next);
    await _persistCurrent(next);
  }

  Future<void> reset({bool saveSession = true}) async {
    final s = state.valueOrNull;
    if (s == null) return;
    final now = DateTime.now();
    var history = s.history;
    if (saveSession && s.count > 0) {
      final session = DhikrSession(
        id: _uuid.v4(),
        title: s.title,
        count: s.count,
        startedAt: s.startedAt,
        endedAt: now,
      );
      history = [session, ...history];
      await _store.saveHistory(s.day, history);
    }
    final next = s.copyWith(count: 0, startedAt: now, history: history);
    state = AsyncData(next);
    await _persistCurrent(next);
  }

  Future<void> _persistCurrent(DhikrState s) async {
    await _store.saveCurrent({
      'dayKey': dk.dayKey(s.day),
      'title': s.title,
      'count': s.count,
      'target': s.target,
      'startedAt': s.startedAt.toIso8601String(),
    });
  }
}

