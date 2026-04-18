class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.checklistId,
    required this.title,
    required this.isCompleted,
    required this.dueDate,
    required this.orderIndex,
    required this.assignedBlockId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String checklistId;
  final String title;
  final bool isCompleted;
  final DateTime? dueDate;
  final int orderIndex;

  /// Optional: if this item has been assigned/moved to a calendar block later.
  final String? assignedBlockId;

  final DateTime createdAt;
  final DateTime updatedAt;

  ChecklistItem copyWith({
    String? title,
    bool? isCompleted,
    DateTime? dueDate,
    int? orderIndex,
    String? assignedBlockId,
    DateTime? updatedAt,
  }) {
    return ChecklistItem(
      id: id,
      checklistId: checklistId,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      dueDate: dueDate ?? this.dueDate,
      orderIndex: orderIndex ?? this.orderIndex,
      assignedBlockId: assignedBlockId ?? this.assignedBlockId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'checklistId': checklistId,
        'title': title,
        'isCompleted': isCompleted,
        'dueDate': dueDate?.toIso8601String(),
        'orderIndex': orderIndex,
        'assignedBlockId': assignedBlockId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static ChecklistItem fromJson(Map<String, dynamic> json) {
    return ChecklistItem(
      id: json['id'] as String,
      checklistId: json['checklistId'] as String,
      title: json['title'] as String,
      isCompleted: json['isCompleted'] as bool? ?? false,
      dueDate: (json['dueDate'] as String?) == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      orderIndex: json['orderIndex'] as int? ?? 0,
      assignedBlockId: json['assignedBlockId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

