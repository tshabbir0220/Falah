class Checklist {
  const Checklist({
    required this.id,
    required this.title,
    required this.type,
    required this.linkedBlockId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final ChecklistType type;
  final String? linkedBlockId;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const Object _unset = Object();

  Checklist copyWith({
    String? title,
    ChecklistType? type,
    Object? linkedBlockId = _unset,
    DateTime? updatedAt,
  }) {
    return Checklist(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      linkedBlockId: identical(linkedBlockId, _unset)
          ? this.linkedBlockId
          : linkedBlockId as String?,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type.name,
        'linkedBlockId': linkedBlockId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static Checklist fromJson(Map<String, dynamic> json) {
    return Checklist(
      id: json['id'] as String,
      title: json['title'] as String,
      type: ChecklistType.values.byName(json['type'] as String),
      linkedBlockId: json['linkedBlockId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

enum ChecklistType { independent, blockLinked }

