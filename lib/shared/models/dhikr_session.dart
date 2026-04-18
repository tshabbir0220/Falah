class DhikrSession {
  const DhikrSession({
    required this.id,
    required this.title,
    required this.count,
    required this.startedAt,
    required this.endedAt,
  });

  final String id;
  final String title;
  final int count;
  final DateTime startedAt;
  final DateTime endedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'count': count,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
      };

  static DhikrSession fromJson(Map<String, dynamic> json) {
    return DhikrSession(
      id: json['id'] as String,
      title: json['title'] as String,
      count: json['count'] as int,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: DateTime.parse(json['endedAt'] as String),
    );
  }
}

