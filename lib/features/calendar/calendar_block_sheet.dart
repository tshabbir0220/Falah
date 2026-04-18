import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/routing/app_routes.dart';
import '../../shared/models/block_type.dart';
import '../../shared/models/calendar_block.dart';
import '../../shared/models/checklist.dart';
import '../checklists/checklists_controller.dart';
import 'calendar_controller.dart';

sealed class _ChecklistPick {}

class _ChecklistPickCancelled extends _ChecklistPick {}

class _ChecklistPickUnlink extends _ChecklistPick {}

class _ChecklistPickId extends _ChecklistPick {
  _ChecklistPickId(this.id);
  final String id;
}

class CalendarBlockSheet extends ConsumerStatefulWidget {
  const CalendarBlockSheet({super.key, required this.initial});

  final CalendarBlock initial;

  @override
  ConsumerState<CalendarBlockSheet> createState() => _CalendarBlockSheetState();
}

class _CalendarBlockSheetState extends ConsumerState<CalendarBlockSheet> {
  late CalendarBlock _block = widget.initial;
  late DateTime _initialDay;
  late DateTime _selectedDay;
  final _title = TextEditingController();
  final _newItem = TextEditingController();

  bool get _isWeekly => _block.recurrence != null;

  @override
  void initState() {
    super.initState();
    _title.text = _block.title;
    _initialDay = DateTime(_block.start.year, _block.start.month, _block.start.day);
    _selectedDay = _initialDay;
  }

  @override
  void dispose() {
    _title.dispose();
    _newItem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(calendarControllerProvider.notifier);
    final checklistsAsync = ref.watch(checklistsControllerProvider);
    final checklists = checklistsAsync.valueOrNull;
    final mq = MediaQuery.of(context);
    final bottomPad = mq.viewInsets.bottom + mq.viewPadding.bottom + 16;
    final isLocked = _block.isLocked;

    final linkedChecklistId = _block.linkedChecklistId;
    final items = linkedChecklistId == null ? const [] : (checklists?.itemsFor(linkedChecklistId) ?? const []);

    final canSave =
        isLocked ? false : (!_isWeekly || (_block.recurrence?.weekdays.isNotEmpty ?? false));

    final prayerStarts = c.prayerStartMinutesForDay(_block.start);
    final warningPrayers = prayerStarts
        .where((e) => _block.startMinutes <= e.$2 && e.$2 < _block.endMinutes)
        .map((e) => e.$1.label)
        .toList();

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(bottom: bottomPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isLocked ? 'Locked block' : 'Edit block',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (!isLocked)
                TextButton.icon(
                  onPressed: () async {
                    await c.deleteUserBlock(_block, previousDay: _initialDay);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLocked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: 0.35),
                border: Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .outlineVariant
                      .withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                'Prayer blocks are locked and can’t be edited.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Schedule', style: Theme.of(context).textTheme.titleSmall),
          ),
          const SizedBox(height: 8),
          if (isLocked)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Locked blocks can’t be rescheduled.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            )
          else ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('One day')),
                ButtonSegment(value: true, label: Text('Repeated')),
              ],
              selected: {_isWeekly},
              onSelectionChanged: (v) {
                final weekly = v.first;
                setState(() {
                  if (weekly) {
                    _block = _block.copyWith(
                      recurrence: CalendarRecurrence.weekly([_block.start.weekday]),
                    );
                  } else {
                    _block = _block.copyWith(recurrence: null);
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            if (!_isWeekly)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDay,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked == null) return;
                        final day = DateTime(picked.year, picked.month, picked.day);
                        setState(() {
                          _selectedDay = day;
                          _block = _block.copyWith(
                            start: DateTime(day.year, day.month, day.day, _block.start.hour, _block.start.minute),
                            end: DateTime(day.year, day.month, day.day, _block.end.hour, _block.end.minute),
                          );
                        });
                      },
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text(DateFormat('EEE, d MMM').format(_selectedDay)),
                    ),
                  ),
                ],
              )
            else
              _WeekdayPicker(
                selected: _block.recurrence?.weekdays ?? const [],
                onChanged: (days) => setState(() {
                  _block = _block.copyWith(
                    recurrence: CalendarRecurrence.weekly(days),
                  );
                }),
              ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            enabled: !isLocked,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _block = _block.copyWith(title: v.trim())),
          ),
          const SizedBox(height: 12),
          if (!isLocked && warningPrayers.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: 0.35),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                'Heads up: this block crosses ${warningPrayers.join(', ')} start time(s).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _TimeButton(
                  label: 'Start',
                  value: _block.start,
                  enabled: !isLocked,
                  onPick: (t) {
                    final d = DateTime(
                      _block.start.year,
                      _block.start.month,
                      _block.start.day,
                      t.hour,
                      t.minute,
                    );
                    if (d.isBefore(_block.end)) {
                      setState(() => _block = _block.copyWith(start: d));
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeButton(
                  label: 'End',
                  value: _block.end,
                  enabled: !isLocked,
                  onPick: (t) {
                    final d = DateTime(
                      _block.end.year,
                      _block.end.month,
                      _block.end.day,
                      t.hour,
                      t.minute,
                    );
                    if (d.isAfter(_block.start)) {
                      setState(() => _block = _block.copyWith(end: d));
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLocked)
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(_block.type.label),
                  ),
                ),
              ],
            )
          else
            DropdownButtonFormField<BlockType>(
              initialValue: _block.type == BlockType.prayer ? BlockType.work : _block.type,
              items: BlockType.values
                  .where((t) => t != BlockType.prayer)
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.label),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _block = _block.copyWith(type: v)),
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Checklist', style: Theme.of(context).textTheme.titleSmall),
          ),
          const SizedBox(height: 8),
          if (isLocked)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Locked blocks don’t have checklists.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickChecklist(context, ref, currentId: _block.linkedChecklistId);
                      if (!context.mounted) return;
                      switch (picked) {
                        case _ChecklistPickCancelled():
                          return;
                        case _ChecklistPickUnlink():
                          setState(() => _block = _block.copyWith(linkedChecklistId: null));
                        case _ChecklistPickId(:final id):
                          setState(() => _block = _block.copyWith(linkedChecklistId: id));
                      }
                    },
                    icon: const Icon(Icons.link),
                    label: Text(linkedChecklistId == null ? 'Link checklist' : 'Change checklist'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final created = await ref
                          .read(checklistsControllerProvider.notifier)
                          .getOrCreateBlockChecklist(blockId: _block.id, blockTitle: _block.title);
                      setState(() => _block = _block.copyWith(linkedChecklistId: created.id));
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('New checklist'),
                  ),
                ),
              ],
            ),
            if (linkedChecklistId != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  checklists?.checklistById(linkedChecklistId)?.title ?? 'Linked checklist',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _block = _block.copyWith(linkedChecklistId: null)),
                  child: const Text('Remove checklist link'),
                ),
              ),
              if (items.isEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'No items yet.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ...items.map(
                (it) => CheckboxListTile(
                  value: it.isCompleted,
                  onChanged: (v) async {
                    if (v == null) return;
                    await ref.read(checklistsControllerProvider.notifier).toggleItemCompleted(
                          checklistId: linkedChecklistId,
                          itemId: it.id,
                          isCompleted: v,
                        );
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(it.title),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  secondary: IconButton(
                    onPressed: () => ref.read(checklistsControllerProvider.notifier).deleteItem(
                          checklistId: linkedChecklistId,
                          itemId: it.id,
                        ),
                    icon: const Icon(Icons.close),
                    tooltip: 'Remove',
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newItem,
                      decoration: const InputDecoration(
                        hintText: 'Add an item',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _addItem(linkedChecklistId),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => _addItem(linkedChecklistId),
                    child: const Text('Add'),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('${AppRoutes.checklist}/$linkedChecklistId');
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open full checklist'),
                ),
              ),
            ],
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: !canSave
                      ? null
                      : () async {
                          final res = await c.upsertUserBlock(
                            _block.copyWith(title: _title.text.trim()),
                            previousDay: widget.initial.start,
                          );
                          if (!context.mounted) return;
                          if (res == CalendarUpsertResult.saved) {
                            final prev = widget.initial.linkedChecklistId;
                            final next = _block.linkedChecklistId;
                            final checklistsN = ref.read(checklistsControllerProvider.notifier);
                            if (prev != null && prev != next) {
                              await checklistsN.unlinkChecklistFromBlock(prev);
                            }
                            if (!context.mounted) return;
                            if (next != null) {
                              await c.linkChecklistToBlock(blockId: _block.id, checklistId: next);
                            }
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                          }
                        },
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }

  Future<void> _addItem(String checklistId) async {
    final text = _newItem.text.trim();
    if (text.isEmpty) return;
    await ref.read(checklistsControllerProvider.notifier).addItem(
          checklistId: checklistId,
          title: text,
        );
    _newItem.clear();
  }

  Future<_ChecklistPick> _pickChecklist(
    BuildContext context,
    WidgetRef ref, {
    required String? currentId,
  }) async {
    final s = ref.read(checklistsControllerProvider).valueOrNull;
    final list = s?.checklists ?? const [];
    if (list.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No checklists yet. Create one first.')),
        );
      }
      return _ChecklistPickCancelled();
    }

    final sorted = [...list]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    final result = await showModalBottomSheet<_ChecklistPick>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return ListView(
          padding: const EdgeInsets.all(8),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Text('Choose checklist', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            ListTile(
              leading: const Icon(Icons.link_off),
              title: const Text('No checklist'),
              subtitle: const Text('Remove the link from this block'),
              onTap: () => Navigator.of(context).pop(_ChecklistPickUnlink()),
            ),
            const Divider(height: 1),
            for (final c in sorted)
              ListTile(
                leading: Icon(
                  c.id == currentId ? Icons.radio_button_checked : Icons.radio_button_off,
                ),
                title: Text(c.title),
                subtitle: Text(
                  c.type == ChecklistType.blockLinked
                      ? 'Linked block: ${c.linkedBlockId ?? 'unknown'}'
                      : 'Independent checklist',
                ),
                onTap: () => Navigator.of(context).pop(_ChecklistPickId(c.id)),
              ),
          ],
        );
      },
    );

    return result ?? _ChecklistPickCancelled();
  }
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({
    required this.selected,
    required this.onChanged,
  });

  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  static const _labels = <int, String>{
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  @override
  Widget build(BuildContext context) {
    final ordered = [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final d in ordered)
          FilterChip(
            label: Text(_labels[d]!),
            selected: selected.contains(d),
            onSelected: (v) {
              final set = {...selected};
              if (v) {
                set.add(d);
              } else {
                set.remove(d);
              }
              final out = set.toList()..sort();
              onChanged(out);
            },
          ),
      ],
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onPick,
  });

  final String label;
  final DateTime value;
  final bool enabled;
  final ValueChanged<TimeOfDay> onPick;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('HH:mm');
    return OutlinedButton(
      onPressed: !enabled
          ? null
          : () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(value),
              );
              if (picked != null) onPick(picked);
            },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(fmt.format(value)),
        ],
      ),
    );
  }
}

