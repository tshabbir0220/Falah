import 'block_type.dart';
import 'block_task.dart';

enum CalendarRecurrenceType { weekly }

class CalendarRecurrence {
  const CalendarRecurrence.weekly(this.weekdays) : type = CalendarRecurrenceType.weekly;

  final CalendarRecurrenceType type;

  /// ISO weekday numbers: 1=Mon ... 7=Sun (matches `DateTime.weekday`).
  final List<int> weekdays;

  CalendarRecurrence copyWith({List<int>? weekdays}) {
    return CalendarRecurrence.weekly(weekdays ?? this.weekdays);
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'weekdays': weekdays,
      };

  static CalendarRecurrence? fromJson(Object? json) {
    if (json == null) return null;
    final m = json as Map<String, dynamic>;
    final type = CalendarRecurrenceType.values.byName(m['type'] as String);
    switch (type) {
      case CalendarRecurrenceType.weekly:
        final days = (m['weekdays'] as List<dynamic>? ?? const [])
            .map((e) => e as int)
            .toList();
        return CalendarRecurrence.weekly(days);
    }
  }
}

class CalendarBlock {
  const CalendarBlock({
    required this.id,
    required this.title,
    required this.type,
    required this.start,
    required this.end,
    required this.isLocked,
    required this.linkedChecklistId,
    required this.recurrence,
    this.legacyTasks = const [],
  });

  final String id;
  final String title;
  final BlockType type;
  final DateTime start;
  final DateTime end;
  final bool isLocked;
  final String? linkedChecklistId;
  final CalendarRecurrence? recurrence;

  /// Backwards-compat: tasks previously lived inside the block JSON.
  /// We migrate these into a block-linked checklist on load.
  final List<BlockTask> legacyTasks;

  int get startMinutes => start.hour * 60 + start.minute;
  int get endMinutes => end.hour * 60 + end.minute;

  CalendarBlock copyWith({
    String? title,
    BlockType? type,
    DateTime? start,
    DateTime? end,
    bool? isLocked,
    String? linkedChecklistId,
    CalendarRecurrence? recurrence,
    List<BlockTask>? legacyTasks,
  }) {
    return CalendarBlock(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      start: start ?? this.start,
      end: end ?? this.end,
      isLocked: isLocked ?? this.isLocked,
      linkedChecklistId: linkedChecklistId ?? this.linkedChecklistId,
      recurrence: recurrence ?? this.recurrence,
      legacyTasks: legacyTasks ?? this.legacyTasks,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type.name,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'isLocked': isLocked,
        'linkedChecklistId': linkedChecklistId,
        'recurrence': recurrence?.toJson(),
      };

  static CalendarBlock fromJson(Map<String, dynamic> json) {
    final legacyTasks = (json['tasks'] as List<dynamic>? ?? const [])
        .map((e) => BlockTask.fromJson(e as Map<String, dynamic>))
        .toList();

    return CalendarBlock(
      id: json['id'] as String,
      title: json['title'] as String,
      type: BlockType.values.byName(json['type'] as String),
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      isLocked: json['isLocked'] as bool? ?? false,
      linkedChecklistId: json['linkedChecklistId'] as String?,
      recurrence: CalendarRecurrence.fromJson(json['recurrence']),
      legacyTasks: legacyTasks,
    );
  }
}

