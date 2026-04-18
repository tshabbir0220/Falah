import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/models/block_type.dart';
import '../../shared/models/calendar_block.dart';
import '../../shared/models/prayer.dart';
import '../../shared/services/calendar_store.dart';
import '../../shared/services/prayer_store.dart';
import '../checklists/checklists_controller.dart';

enum CalendarViewMode { day, week }

class CalendarState {
  const CalendarState({
    required this.selectedDay,
    required this.viewMode,
    required this.userBlocks,
  });

  final DateTime selectedDay; // normalized to date
  final CalendarViewMode viewMode;
  final List<CalendarBlock> userBlocks;

  CalendarState copyWith({
    DateTime? selectedDay,
    CalendarViewMode? viewMode,
    List<CalendarBlock>? userBlocks,
  }) {
    return CalendarState(
      selectedDay: selectedDay ?? this.selectedDay,
      viewMode: viewMode ?? this.viewMode,
      userBlocks: userBlocks ?? this.userBlocks,
    );
  }
}

final calendarControllerProvider =
    AsyncNotifierProvider<CalendarController, CalendarState>(
  CalendarController.new,
);

class CalendarController extends AsyncNotifier<CalendarState> {
  static const _uuid = Uuid();

  @override
  Future<CalendarState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = CalendarStore(prefs);
    _prayerStore = PrayerStore(prefs);
    // Ensure checklists are initialized before we attempt migration.
    await ref.watch(checklistsControllerProvider.future);
    final today = _dayOnly(DateTime.now());
    var blocks = await _loadUserBlocksForDay(today);

    return CalendarState(
      selectedDay: today,
      viewMode: CalendarViewMode.day,
      userBlocks: _sort(blocks),
    );
  }

  late CalendarStore _store;
  late PrayerStore _prayerStore;

  DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  List<CalendarBlock> _materializeRecurringForDay(DateTime day, List<CalendarBlock> recurring) {
    final d = _dayOnly(day);
    return recurring.where((b) {
      final r = b.recurrence;
      if (r == null) return false;
      return r.weekdays.contains(d.weekday);
    }).map((b) {
      final start = DateTime(d.year, d.month, d.day, b.start.hour, b.start.minute);
      final end = DateTime(d.year, d.month, d.day, b.end.hour, b.end.minute);
      return b.copyWith(start: start, end: end);
    }).toList();
  }

  Future<List<CalendarBlock>> _loadUserBlocksForDay(DateTime day) async {
    var blocks = _store.loadDay(day);
    blocks = await _migrateLegacyTasksForDay(day, blocks);
    final recurring = _store.loadRecurring();
    blocks = [...blocks, ..._materializeRecurringForDay(day, recurring)];
    return blocks;
  }

  List<CalendarBlock> _sort(List<CalendarBlock> blocks) {
    final list = [...blocks];
    list.sort((a, b) => a.start.compareTo(b.start));
    return list;
  }

  List<CalendarBlock> prayerBlocksForDay(DateTime day) {
    final d = _dayOnly(day);
    final times = _prayerStore.loadTimes();
    DateTime atMinutes(int minutes) =>
        DateTime(d.year, d.month, d.day).add(Duration(minutes: minutes));

    const duration = Duration(minutes: 20);
    return Prayer.values.map((p) {
      final t = times[p]!;
      final start = atMinutes(t.hour * 60 + t.minute);
      return CalendarBlock(
        id: 'prayer_${p.name}_${d.toIso8601String()}',
        title: p.label,
        type: BlockType.prayer,
        start: start,
        end: start.add(duration),
        isLocked: true,
        linkedChecklistId: null,
        recurrence: null,
      );
    }).toList();
  }

  List<CalendarBlock> allBlocksForSelectedDay(CalendarState s) {
    return _sort([...s.userBlocks]);
  }

  Future<void> setSelectedDay(DateTime day) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final d = _dayOnly(day);
    final blocks = await _loadUserBlocksForDay(d);
    state = AsyncData(current.copyWith(selectedDay: d, userBlocks: _sort(blocks)));
  }

  void setViewMode(CalendarViewMode mode) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(viewMode: mode));
  }

  Future<CalendarUpsertResult> upsertUserBlock(
    CalendarBlock block, {
    DateTime? previousDay,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return CalendarUpsertResult.notReady;
    final selectedDay = current.selectedDay;
    final day = _dayOnly(block.start);

    if (block.recurrence != null) {
      final existing = _store.loadRecurring();
      final idx = existing.indexWhere((b) => b.id == block.id);
      final updated = [...existing];
      if (idx >= 0) {
        updated[idx] = block;
      } else {
        updated.add(block);
      }
      await _store.saveRecurring(updated);
    } else {
      final oldDay = previousDay == null ? null : _dayOnly(previousDay);
      if (oldDay != null && (oldDay.year != day.year || oldDay.month != day.month || oldDay.day != day.day)) {
        final oldList = _store.loadDay(oldDay);
        final pruned = oldList.where((b) => b.id != block.id).toList();
        await _store.saveDay(oldDay, pruned);
      }
      final dayList = _store.loadDay(day);
      final i = dayList.indexWhere((b) => b.id == block.id);
      final updated = [...dayList];
      if (i >= 0) {
        updated[i] = block;
      } else {
        updated.add(block);
      }
      await _store.saveDay(day, _sort(updated));
    }

    // Refresh the currently visible day, since recurring blocks can affect other dates.
    final refreshed = await _loadUserBlocksForDay(selectedDay);
    state = AsyncData(current.copyWith(userBlocks: _sort(refreshed)));
    return CalendarUpsertResult.saved;
  }

  Future<void> deleteUserBlock(CalendarBlock block, {DateTime? previousDay}) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final selectedDay = current.selectedDay;

    if (block.recurrence != null) {
      final existing = _store.loadRecurring();
      final updated = existing.where((b) => b.id != block.id).toList();
      await _store.saveRecurring(updated);
    } else {
      final day = _dayOnly(previousDay ?? block.start);
      final dayList = _store.loadDay(day);
      final updated = dayList.where((b) => b.id != block.id).toList();
      await _store.saveDay(day, _sort(updated));
    }

    final refreshed = await _loadUserBlocksForDay(selectedDay);
    state = AsyncData(current.copyWith(userBlocks: _sort(refreshed)));
  }

  Future<void> linkChecklistToBlock({
    required String blockId,
    required String checklistId,
  }) async {
    final checklists = ref.read(checklistsControllerProvider.notifier);
    await checklists.linkChecklistToBlock(checklistId: checklistId, blockId: blockId);
    await _clearLinkedChecklistFromOtherBlocks(
      checklistId: checklistId,
      keepBlockId: blockId,
    );

    final b = await findBlockById(blockId);
    if (b == null) return;
    if (b.linkedChecklistId == checklistId) return;
    await upsertUserBlock(b.copyWith(linkedChecklistId: checklistId));
  }

  Future<void> unlinkChecklistFromBlock({
    required String blockId,
    required String checklistId,
  }) async {
    final checklists = ref.read(checklistsControllerProvider.notifier);
    await checklists.unlinkChecklistFromBlock(checklistId);

    final b = await findBlockById(blockId);
    if (b == null) return;
    if (b.linkedChecklistId != checklistId) return;
    await upsertUserBlock(b.copyWith(linkedChecklistId: null));
  }

  Future<CalendarBlock?> findBlockById(String blockId) async {
    CalendarBlock? pick(Iterable<CalendarBlock> blocks) {
      for (final b in blocks) {
        if (b.id == blockId) return b;
      }
      return null;
    }

    final current = state.valueOrNull;
    if (current != null) {
      final hit = pick(current.userBlocks);
      if (hit != null) return hit;
    }

    // Best-effort scan of recent persisted days (blocks are stored per-day).
    final anchor = _dayOnly(current?.selectedDay ?? DateTime.now());
    for (var i = -400; i <= 400; i++) {
      final d = anchor.add(Duration(days: i));
      final dayBlocks = _store.loadDay(d);
      final hit = pick(dayBlocks);
      if (hit != null) return hit;
    }

    final recurring = _store.loadRecurring();
    return pick(recurring);
  }

  Future<void> _clearLinkedChecklistFromOtherBlocks({
    required String checklistId,
    required String keepBlockId,
  }) async {
    final anchor = _dayOnly(state.valueOrNull?.selectedDay ?? DateTime.now());
    for (var i = -400; i <= 400; i++) {
      final d = anchor.add(Duration(days: i));
      var dayBlocks = _store.loadDay(d);
      if (dayBlocks.isEmpty) continue;

      var changed = false;
      final out = <CalendarBlock>[];
      for (final b in dayBlocks) {
        if (b.id != keepBlockId && b.linkedChecklistId == checklistId) {
          out.add(b.copyWith(linkedChecklistId: null));
          changed = true;
        } else {
          out.add(b);
        }
      }
      if (changed) await _store.saveDay(d, _sort(out));
    }

    var recurring = _store.loadRecurring();
    var recChanged = false;
    final recOut = <CalendarBlock>[];
    for (final b in recurring) {
      if (b.id != keepBlockId && b.linkedChecklistId == checklistId) {
        recOut.add(b.copyWith(linkedChecklistId: null));
        recChanged = true;
      } else {
        recOut.add(b);
      }
    }
    if (recChanged) await _store.saveRecurring(recOut);
  }

  /// Prayer start markers for the day (minutes since midnight).
  List<(Prayer prayer, int minutes)> prayerStartMinutesForDay(DateTime day) {
    final times = _prayerStore.loadTimes();
    final out = <(Prayer, int)>[];
    for (final p in Prayer.values) {
      final t = times[p]!;
      out.add((p, t.hour * 60 + t.minute));
    }
    out.sort((a, b) => a.$2.compareTo(b.$2));
    return out;
  }

  CalendarBlock newEmptyBlock({
    required DateTime day,
    required DateTime start,
    required DateTime end,
  }) {
    final d = _dayOnly(day);
    final s = DateTime(d.year, d.month, d.day, start.hour, start.minute);
    final e = DateTime(d.year, d.month, d.day, end.hour, end.minute);
    return CalendarBlock(
      id: _uuid.v4(),
      title: 'New block',
      type: BlockType.work,
      start: s,
      end: e.isAfter(s) ? e : s.add(const Duration(minutes: 30)),
      isLocked: false,
      linkedChecklistId: null,
      recurrence: null,
    );
  }

  Future<List<CalendarBlock>> _migrateLegacyTasksForDay(
    DateTime day,
    List<CalendarBlock> blocks,
  ) async {
    if (blocks.isEmpty) return blocks;
    final checklists = ref.read(checklistsControllerProvider.notifier);

    var changed = false;
    final out = <CalendarBlock>[];

    for (final b in blocks) {
      if (b.isLocked) {
        out.add(b);
        continue;
      }

      if (b.legacyTasks.isEmpty) {
        out.add(b.copyWith(legacyTasks: const []));
        continue;
      }

      final checklist = await checklists.getOrCreateBlockChecklist(
        blockId: b.id,
        blockTitle: b.title,
      );
      await checklists.addLegacyItemsToChecklist(
        checklistId: checklist.id,
        items: b.legacyTasks.map((t) => (t.title, t.isDone)).toList(),
      );

      out.add(
        b.copyWith(
          linkedChecklistId: checklist.id,
          legacyTasks: const [],
        ),
      );
      changed = true;
    }

    if (changed) {
      // Persist migrated blocks without embedding tasks.
      await _store.saveDay(day, out);
    }

    return out;
  }
}

enum CalendarUpsertResult {
  saved,
  notReady,
}

