class Goal {
  const Goal({
    required this.id,
    required this.statement,
    required this.deadline,
  });

  final String id;
  final String statement;
  final DateTime deadline;

  Goal copyWith({String? statement, DateTime? deadline}) {
    return Goal(
      id: id,
      statement: statement ?? this.statement,
      deadline: deadline ?? this.deadline,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'statement': statement,
        'deadline': deadline.toIso8601String(),
      };

  static Goal fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] as String,
      statement: json['statement'] as String,
      deadline: DateTime.parse(json['deadline'] as String),
    );
  }
}

