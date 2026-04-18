import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/routing/app_routes.dart';
import '../calendar/calendar_controller.dart';
import '../checklists/checklists_controller.dart';
import '../prayer/prayer_controller.dart';
import '../routine/routine_controller.dart';
import '../../shared/models/calendar_block.dart';
import '../../shared/models/prayer.dart';
import '../../shared/models/routine_item.dart';
import 'dashboard_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(calendarControllerProvider).valueOrNull;
    final checklists = ref.watch(checklistsControllerProvider).valueOrNull;
    final prayer = ref.watch(prayerControllerProvider).valueOrNull;
    final routine = ref.watch(routineControllerProvider).valueOrNull;
    final routineProgress = ref.watch(routineProgressProvider).valueOrNull;

    final now = DateTime.now();
    final day = calendar?.selectedDay ?? DateTime(now.year, now.month, now.day);

    final nextPrayer = _nextPrayerInfo(prayer, now);
    final todayBlocks = calendar == null
        ? const <CalendarBlock>[]
        : ref.read(calendarControllerProvider.notifier).allBlocksForSelectedDay(calendar);
    final upcomingBlocks = _upcomingBlocks(todayBlocks, now).take(3).toList();

    final todayTasks = _todayTasksFromBlocks(todayBlocks, checklists).take(5).toList();
    final doneCount = routine == null || routineProgress == null
        ? 0
        : routine.where((i) => routineProgress.doneIds.contains(i.id)).length;

    final progress = _homeProgress(
      prayer: prayer,
      routine: routine,
      routineProgress: routineProgress,
      blocks: todayBlocks,
      checklists: checklists,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Falah')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: 'Today’s progress',
            trailing: Text(
              progress.total == 0 ? '—' : '${progress.done}/${progress.total}',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            child: Row(
              children: [
                _CompletionWheel(
                  done: progress.done,
                  total: progress.total,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress.total == 0
                            ? 'Add a few trackable habits (prayers, routine, block checklists) to see your completion ring fill up.'
                            : 'Includes prayers, morning routine, and checklist items linked from today’s calendar blocks.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              height: 1.25,
                            ),
                      ),
                      const SizedBox(height: 10),
                      _ProgressLine(
                        label: 'Prayers',
                        done: progress.prayersDone,
                        total: progress.prayersTotal,
                      ),
                      const SizedBox(height: 6),
                      _ProgressLine(
                        label: 'Routine',
                        done: progress.routineDone,
                        total: progress.routineTotal,
                      ),
                      const SizedBox(height: 6),
                      _ProgressLine(
                        label: 'Tasks',
                        done: progress.tasksDone,
                        total: progress.tasksTotal,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Next prayer',
            trailing: TextButton(
              onPressed: () => context.go(AppRoutes.prayer),
              child: const Text('Tracker'),
            ),
            child: nextPrayer == null
                ? Text(
                    'Set your prayer times in the Prayer Tracker.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                : Row(
                    children: [
                      _Pill(
                        icon: Icons.lock_clock,
                        text: nextPrayer.$1.label,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        nextPrayer.$2,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Spacer(),
                      Text(
                        nextPrayer.$3,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),

          _SectionCard(
            title: 'Today',
            trailing: TextButton(
              onPressed: () => context.go(AppRoutes.calendar),
              child: const Text('Open calendar'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEE, d MMM').format(day),
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                if (upcomingBlocks.isEmpty)
                  Text(
                    'No upcoming blocks. Add a block to structure the day.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                else
                  ...upcomingBlocks.map((b) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _MiniBlockRow(
                          title: b.title,
                          time: '${DateFormat('HH:mm').format(b.start)}–${DateFormat('HH:mm').format(b.end)}',
                          isLocked: b.isLocked,
                        ),
                      )),
              ],
            ),
          ),
          const SizedBox(height: 12),

          _SectionCard(
            title: 'Today’s 5 tasks',
            trailing: TextButton(
              onPressed: () => context.go(AppRoutes.checklist),
              child: const Text('Checklist'),
            ),
            child: todayTasks.isEmpty
                ? Text(
                    'No tasks yet. Add tasks inside calendar blocks.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                : Column(
                    children: [
                      for (final t in todayTasks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Icon(
                                t.$2 ? Icons.check_circle : Icons.circle_outlined,
                                size: 18,
                                color: t.$2
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t.$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),

          _SectionCard(
            title: 'Morning routine',
            trailing: routine == null
                ? const SizedBox.shrink()
                : Text(
                    '$doneCount/4',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
            child: routine == null || routineProgress == null
                ? const SizedBox(
                    height: 44,
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : Column(
                    children: [
                      for (final item in routine)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => ref
                                .read(routineProgressProvider.notifier)
                                .toggleDone(item.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: routineProgress.doneIds.contains(item.id),
                                    onChanged: (_) => ref
                                        .read(routineProgressProvider.notifier)
                                        .toggleDone(item.id),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => context.push(AppRoutes.routine),
                          child: const Text('Edit routine'),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

(Prayer, String, String)? _nextPrayerInfo(PrayerState? s, DateTime now) {
  if (s == null) return null;
  final minutesNow = now.hour * 60 + now.minute;

  final items = Prayer.values.map((p) {
    final t = s.times[p]!;
    final minutes = t.hour * 60 + t.minute;
    return (p, minutes);
  }).toList()
    ..sort((a, b) => a.$2.compareTo(b.$2));

  final next = items.firstWhere(
    (e) => e.$2 >= minutesNow,
    orElse: () => items.first,
  );

  final isTomorrow = next.$2 < minutesNow;
  final hh = (next.$2 ~/ 60).toString().padLeft(2, '0');
  final mm = (next.$2 % 60).toString().padLeft(2, '0');
  final label = isTomorrow ? 'Tomorrow' : 'Today';
  final inMins = isTomorrow ? (24 * 60 - minutesNow + next.$2) : (next.$2 - minutesNow);
  final eta = inMins <= 0 ? 'now' : 'in ${inMins}m';
  return (next.$1, '$hh:$mm', '$label • $eta');
}

List<CalendarBlock> _upcomingBlocks(List<CalendarBlock> blocks, DateTime now) {
  final out = blocks
      .where((b) => b.end.isAfter(now.subtract(const Duration(minutes: 1))))
      .toList();
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

List<(String, bool)> _todayTasksFromBlocks(
  List<CalendarBlock> blocks,
  ChecklistsState? checklists,
) {
  final out = <(String, bool)>[];
  for (final b in blocks) {
    if (b.isLocked) continue;
    final id = b.linkedChecklistId;
    if (id == null) continue;
    final items = checklists?.itemsFor(id) ?? const [];
    for (final it in items) {
      out.add((it.title, it.isCompleted));
    }
  }
  // prioritize unfinished first
  out.sort((a, b) => (a.$2 ? 1 : 0).compareTo(b.$2 ? 1 : 0));
  return out;
}

class _HomeProgress {
  const _HomeProgress({
    required this.prayersDone,
    required this.prayersTotal,
    required this.routineDone,
    required this.routineTotal,
    required this.tasksDone,
    required this.tasksTotal,
  });

  final int prayersDone;
  final int prayersTotal;
  final int routineDone;
  final int routineTotal;
  final int tasksDone;
  final int tasksTotal;

  int get done => prayersDone + routineDone + tasksDone;
  int get total => prayersTotal + routineTotal + tasksTotal;
}

_HomeProgress _homeProgress({
  required PrayerState? prayer,
  required List<RoutineItem>? routine,
  required RoutineProgressState? routineProgress,
  required List<CalendarBlock> blocks,
  required ChecklistsState? checklists,
}) {
  var prayersDone = 0;
  var prayersTotal = 0;
  if (prayer != null) {
    prayersTotal = prayer.logs.length;
    prayersDone = prayer.logs.where((l) => l.completedAt != null).length;
  }

  var routineDone = 0;
  var routineTotal = 0;
  if (routine != null && routineProgress != null) {
    routineTotal = routine.length;
    for (final i in routine) {
      if (routineProgress.doneIds.contains(i.id)) routineDone++;
    }
  }

  var tasksDone = 0;
  var tasksTotal = 0;
  for (final b in blocks) {
    if (b.isLocked) continue;
    final id = b.linkedChecklistId;
    if (id == null) continue;
    final items = checklists?.itemsFor(id) ?? const [];
    tasksTotal += items.length;
    tasksDone += items.where((it) => it.isCompleted).length;
  }

  return _HomeProgress(
    prayersDone: prayersDone,
    prayersTotal: prayersTotal,
    routineDone: routineDone,
    routineTotal: routineTotal,
    tasksDone: tasksDone,
    tasksTotal: tasksTotal,
  );
}

class _CompletionWheel extends StatelessWidget {
  const _CompletionWheel({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = total <= 0 ? null : (done / total).clamp(0.0, 1.0);
    final label = pct == null ? '—' : '${(pct * 100).round()}%';

    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(112, 112),
            painter: _WheelPainter(
              progress: pct,
              trackColor: cs.outlineVariant.withValues(alpha: 0.35),
              valueColor: cs.primary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'done',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.progress,
    required this.trackColor,
    required this.valueColor,
  });

  final double? progress;
  final Color trackColor;
  final Color valueColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 10.0;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final value = Paint()
      ..color = valueColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    const start = -math.pi / 2;
    const sweep = math.pi * 2;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      track,
    );

    if (progress != null && progress! > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep * progress!,
        false,
        value,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.valueColor != valueColor;
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.label, required this.done, required this.total});

  final String label;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = total == 0 ? '$label: —' : '$label: $done/$total';
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing = const SizedBox.shrink(),
  });

  final String title;
  final Widget child;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onPrimaryContainer),
          const SizedBox(width: 8),
          Text(
            text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _MiniBlockRow extends StatelessWidget {
  const _MiniBlockRow({required this.title, required this.time, required this.isLocked});
  final String title;
  final String time;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          isLocked ? Icons.lock : Icons.square_rounded,
          size: 16,
          color: isLocked ? cs.primary : cs.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          time,
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

// (Removed old quick-link cards in favor of the Phase 2 dashboard sections.)

