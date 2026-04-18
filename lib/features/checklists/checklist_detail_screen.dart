import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/checklist.dart';
import '../../shared/models/checklist_item.dart';
import '../calendar/calendar_controller.dart';
import 'checklists_controller.dart';

class ChecklistDetailScreen extends ConsumerStatefulWidget {
  const ChecklistDetailScreen({super.key, required this.checklistId});

  final String checklistId;

  @override
  ConsumerState<ChecklistDetailScreen> createState() => _ChecklistDetailScreenState();
}

class _ChecklistDetailScreenState extends ConsumerState<ChecklistDetailScreen> {
  final _newItem = TextEditingController();

  @override
  void dispose() {
    _newItem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(checklistsControllerProvider);

    return asyncState.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Checklist')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(title: const Text('Checklist')),
        body: Center(child: Text('Failed to load: $e')),
      ),
      data: (s) {
        final checklist = s.checklistById(widget.checklistId);
        if (checklist == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Checklist')),
            body: const Center(child: Text('Checklist not found')),
          );
        }

        final items = s.itemsFor(checklist.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(checklist.title),
            actions: [
              IconButton(
                tooltip: 'Delete checklist',
                onPressed: () async {
                  final ok = await _confirmDelete(context);
                  if (!ok) return;
                  await ref.read(checklistsControllerProvider.notifier).deleteChecklist(checklist.id);
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Linking', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              if (checklist.linkedBlockId != null)
                Text(
                  'Linked to calendar block: ${checklist.linkedBlockId}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                )
              else
                Text(
                  'Not linked to a calendar block.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _linkChecklistToBlock(context, ref, checklist: checklist),
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: const Text('Choose block'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: checklist.linkedBlockId == null
                          ? null
                          : () async {
                              final blockId = checklist.linkedBlockId;
                              if (blockId == null) return;
                              await ref.read(calendarControllerProvider.notifier).unlinkChecklistFromBlock(
                                    blockId: blockId,
                                    checklistId: checklist.id,
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Unlinked from calendar block')),
                                );
                              }
                            },
                      icon: const Icon(Icons.link_off),
                      label: const Text('Unlink'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                Text(
                  'No items yet.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                ...items.map((it) => _ItemTile(checklist: checklist, item: it)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newItem,
                      decoration: const InputDecoration(
                        hintText: 'Add an item',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _addItem(checklist.id),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => _addItem(checklist.id),
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addItem(String checklistId) async {
    final text = _newItem.text.trim();
    if (text.isEmpty) return;
    await ref.read(checklistsControllerProvider.notifier).addItem(checklistId: checklistId, title: text);
    _newItem.clear();
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    return (await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete checklist?'),
            content: const Text('This will delete the checklist and all its items.'),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
            ],
          ),
        )) ??
        false;
  }
}

Future<void> _linkChecklistToBlock(
  BuildContext context,
  WidgetRef ref, {
  required Checklist checklist,
}) async {
  final cal = ref.read(calendarControllerProvider).valueOrNull;
  if (cal == null) return;
  final blocks = ref
      .read(calendarControllerProvider.notifier)
      .allBlocksForSelectedDay(cal)
      .where((b) => !b.isLocked)
      .toList();

  if (blocks.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Create a calendar block first (Day view).')),
    );
    return;
  }

  final selected = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => ListView(
      padding: const EdgeInsets.all(8),
      children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text('Link checklist to block', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        for (final b in blocks)
          ListTile(
            title: Text(b.title),
            subtitle: Text(
              '${b.start.hour.toString().padLeft(2, '0')}:${b.start.minute.toString().padLeft(2, '0')}'
              '–${b.end.hour.toString().padLeft(2, '0')}:${b.end.minute.toString().padLeft(2, '0')}',
            ),
            onTap: () => Navigator.of(context).pop(b.id),
          ),
      ],
    ),
  );

  if (selected == null) return;

  await ref.read(calendarControllerProvider.notifier).linkChecklistToBlock(
        blockId: selected,
        checklistId: checklist.id,
      );

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Checklist linked')));
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.checklist, required this.item});

  final Checklist checklist;
  final ChecklistItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canAssign = checklist.type == ChecklistType.independent;

    return CheckboxListTile(
      value: item.isCompleted,
      onChanged: (v) async {
        if (v == null) return;
        await ref.read(checklistsControllerProvider.notifier).toggleItemCompleted(
              checklistId: checklist.id,
              itemId: item.id,
              isCompleted: v,
            );
      },
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(item.title),
      dense: true,
      contentPadding: EdgeInsets.zero,
      secondary: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canAssign)
            IconButton(
              tooltip: 'Assign to calendar block',
              onPressed: () => _assignToBlock(context, ref),
              icon: const Icon(Icons.calendar_month_outlined),
            ),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => ref.read(checklistsControllerProvider.notifier).deleteItem(
                  checklistId: checklist.id,
                  itemId: item.id,
                ),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Future<void> _assignToBlock(BuildContext context, WidgetRef ref) async {
    final cal = ref.read(calendarControllerProvider).valueOrNull;
    if (cal == null) return;
    final blocks = ref
        .read(calendarControllerProvider.notifier)
        .allBlocksForSelectedDay(cal)
        .where((b) => !b.isLocked)
        .toList();

    if (blocks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a calendar block first to assign items.')),
      );
      return;
    }

    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        padding: const EdgeInsets.all(8),
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Assign to block', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          for (final b in blocks)
            ListTile(
              title: Text(b.title),
              subtitle: Text('${b.start.hour.toString().padLeft(2, '0')}:${b.start.minute.toString().padLeft(2, '0')}'
                  '–${b.end.hour.toString().padLeft(2, '0')}:${b.end.minute.toString().padLeft(2, '0')}'),
              onTap: () => Navigator.of(context).pop(b.id),
            ),
        ],
      ),
    );

    if (selected == null) return;
    final block = blocks.firstWhere((b) => b.id == selected);

    final controller = ref.read(checklistsControllerProvider.notifier);
    await ref.read(calendarControllerProvider.notifier).linkChecklistToBlock(
          blockId: block.id,
          checklistId: checklist.id,
        );
    await controller.moveItemToBlock(
      fromChecklistId: checklist.id,
      itemId: item.id,
      blockId: block.id,
      blockTitle: block.title,
    );
  }
}

