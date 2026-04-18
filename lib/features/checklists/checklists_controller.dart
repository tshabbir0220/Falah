import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers/shared_prefs_provider.dart';
import '../../shared/models/checklist.dart';
import '../../shared/models/checklist_item.dart';
import '../../shared/services/checklist_store.dart';

class ChecklistsState {
  const ChecklistsState({
    required this.checklists,
    required this.itemsByChecklistId,
  });

  final List<Checklist> checklists;
  final Map<String, List<ChecklistItem>> itemsByChecklistId;

  List<ChecklistItem> itemsFor(String checklistId) =>
      itemsByChecklistId[checklistId] ?? const [];

  Checklist? checklistById(String id) =>
      checklists.where((c) => c.id == id).firstOrNull;

  Checklist? checklistLinkedToBlock(String blockId) => checklists
      .where((c) => c.linkedBlockId == blockId && c.type == ChecklistType.blockLinked)
      .firstOrNull;
}

final checklistsControllerProvider =
    AsyncNotifierProvider<ChecklistsController, ChecklistsState>(
  ChecklistsController.new,
);

class ChecklistsController extends AsyncNotifier<ChecklistsState> {
  static const _uuid = Uuid();

  late ChecklistStore _store;

  @override
  Future<ChecklistsState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    _store = ChecklistStore(prefs);
    final checklists = _store.loadChecklists();
    final items = <String, List<ChecklistItem>>{};
    for (final c in checklists) {
      items[c.id] = _sortItems(_store.loadItems(c.id));
    }
    return ChecklistsState(checklists: _sortChecklists(checklists), itemsByChecklistId: items);
  }

  List<Checklist> _sortChecklists(List<Checklist> list) {
    final out = [...list];
    out.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return out;
  }

  List<ChecklistItem> _sortItems(List<ChecklistItem> list) {
    final out = [...list];
    out.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    return out;
  }

  Future<Checklist> createChecklist({
    required String title,
    required ChecklistType type,
    String? linkedBlockId,
  }) async {
    final current = state.valueOrNull;
    if (current == null) throw StateError('Checklists not ready');
    final now = DateTime.now();
    final checklist = Checklist(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? 'Untitled checklist' : title.trim(),
      type: type,
      linkedBlockId: linkedBlockId,
      createdAt: now,
      updatedAt: now,
    );
    final updated = [checklist, ...current.checklists];
    await _store.saveChecklists(updated);
    state = AsyncData(
      ChecklistsState(
        checklists: _sortChecklists(updated),
        itemsByChecklistId: {...current.itemsByChecklistId, checklist.id: const []},
      ),
    );
    return checklist;
  }

  Future<Checklist> getOrCreateBlockChecklist({
    required String blockId,
    required String blockTitle,
  }) async {
    final current = state.valueOrNull;
    if (current == null) throw StateError('Checklists not ready');

    final existing = current.checklistLinkedToBlock(blockId);
    if (existing != null) return existing;

    return createChecklist(
      title: '$blockTitle checklist',
      type: ChecklistType.blockLinked,
      linkedBlockId: blockId,
    );
  }

  /// Point this checklist at a calendar block (and clear any previous block link on this checklist).
  Future<void> linkChecklistToBlock({
    required String checklistId,
    required String blockId,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final now = DateTime.now();

    // If another checklist is already linked to this block, detach it first.
    final detached = current.checklists
        .map((c) {
          if (c.id == checklistId) {
            return c.copyWith(
              type: ChecklistType.blockLinked,
              linkedBlockId: blockId,
              updatedAt: now,
            );
          }
          if (c.type == ChecklistType.blockLinked && c.linkedBlockId == blockId) {
            return c.copyWith(
              type: ChecklistType.independent,
              linkedBlockId: null,
              updatedAt: now,
            );
          }
          return c;
        })
        .toList();

    await _store.saveChecklists(detached);
    state = AsyncData(
      ChecklistsState(
        checklists: _sortChecklists(detached),
        itemsByChecklistId: current.itemsByChecklistId,
      ),
    );
  }

  Future<void> unlinkChecklistFromBlock(String checklistId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final now = DateTime.now();
    final list = current.checklists
        .map((c) {
          if (c.id != checklistId) return c;
          return c.copyWith(
            type: ChecklistType.independent,
            linkedBlockId: null,
            updatedAt: now,
          );
        })
        .toList();
    await _store.saveChecklists(list);
    state = AsyncData(
      ChecklistsState(
        checklists: _sortChecklists(list),
        itemsByChecklistId: current.itemsByChecklistId,
      ),
    );
  }

  Future<void> renameChecklist(String checklistId, String title) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final now = DateTime.now();
    final list = current.checklists
        .map((c) => c.id == checklistId ? c.copyWith(title: title.trim(), updatedAt: now) : c)
        .toList();
    await _store.saveChecklists(list);
    state = AsyncData(
      ChecklistsState(checklists: _sortChecklists(list), itemsByChecklistId: current.itemsByChecklistId),
    );
  }

  Future<void> deleteChecklist(String checklistId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final list = current.checklists.where((c) => c.id != checklistId).toList();
    final items = {...current.itemsByChecklistId}..remove(checklistId);
    await _store.saveChecklists(list);
    await _store.deleteChecklistItems(checklistId);
    state = AsyncData(ChecklistsState(checklists: _sortChecklists(list), itemsByChecklistId: items));
  }

  Future<ChecklistItem> addItem({
    required String checklistId,
    required String title,
    DateTime? dueDate,
  }) async {
    final current = state.valueOrNull;
    if (current == null) throw StateError('Checklists not ready');
    final text = title.trim();
    if (text.isEmpty) throw ArgumentError('title is empty');

    final now = DateTime.now();
    final items = [...current.itemsFor(checklistId)];
    final nextOrder = items.isEmpty ? 0 : (items.map((i) => i.orderIndex).reduce((a, b) => a > b ? a : b) + 1);
    final item = ChecklistItem(
      id: _uuid.v4(),
      checklistId: checklistId,
      title: text,
      isCompleted: false,
      dueDate: dueDate,
      orderIndex: nextOrder,
      assignedBlockId: null,
      createdAt: now,
      updatedAt: now,
    );
    items.add(item);
    await _store.saveItems(checklistId, items);
    await _touchChecklist(checklistId);
    state = AsyncData(
      ChecklistsState(
        checklists: state.value!.checklists,
        itemsByChecklistId: {...current.itemsByChecklistId, checklistId: _sortItems(items)},
      ),
    );
    return item;
  }

  Future<void> toggleItemCompleted({
    required String checklistId,
    required String itemId,
    required bool isCompleted,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final now = DateTime.now();
    final items = current.itemsFor(checklistId)
        .map((i) => i.id == itemId ? i.copyWith(isCompleted: isCompleted, updatedAt: now) : i)
        .toList();
    await _store.saveItems(checklistId, items);
    await _touchChecklist(checklistId);
    state = AsyncData(
      ChecklistsState(
        checklists: state.value!.checklists,
        itemsByChecklistId: {...current.itemsByChecklistId, checklistId: _sortItems(items)},
      ),
    );
  }

  Future<void> deleteItem({
    required String checklistId,
    required String itemId,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final items = current.itemsFor(checklistId).where((i) => i.id != itemId).toList();
    await _store.saveItems(checklistId, items);
    await _touchChecklist(checklistId);
    state = AsyncData(
      ChecklistsState(
        checklists: state.value!.checklists,
        itemsByChecklistId: {...current.itemsByChecklistId, checklistId: _sortItems(items)},
      ),
    );
  }

  Future<void> moveItemToBlock({
    required String fromChecklistId,
    required String itemId,
    required String blockId,
    required String blockTitle,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final item = current.itemsFor(fromChecklistId).where((i) => i.id == itemId).firstOrNull;
    if (item == null) return;

    final target = await getOrCreateBlockChecklist(blockId: blockId, blockTitle: blockTitle);

    // Add to target checklist.
    await addItem(checklistId: target.id, title: item.title, dueDate: item.dueDate);

    // Remove from source checklist.
    await deleteItem(checklistId: fromChecklistId, itemId: itemId);
  }

  Future<void> addLegacyItemsToChecklist({
    required String checklistId,
    required List<(String title, bool isDone)> items,
  }) async {
    for (final it in items) {
      final created = await addItem(checklistId: checklistId, title: it.$1);
      if (it.$2) {
        await toggleItemCompleted(checklistId: checklistId, itemId: created.id, isCompleted: true);
      }
    }
  }

  Future<void> _touchChecklist(String checklistId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final now = DateTime.now();
    final list = current.checklists
        .map((c) => c.id == checklistId ? c.copyWith(updatedAt: now) : c)
        .toList();
    await _store.saveChecklists(list);
    // keep items map as-is
    state = AsyncData(ChecklistsState(checklists: _sortChecklists(list), itemsByChecklistId: current.itemsByChecklistId));
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

