class RoutineItem {
  const RoutineItem({required this.id, required this.title});

  final String id;
  final String title;

  RoutineItem copyWith({String? title}) => RoutineItem(id: id, title: title ?? this.title);

  Map<String, dynamic> toJson() => {'id': id, 'title': title};

  static RoutineItem fromJson(Map<String, dynamic> json) {
    return RoutineItem(
      id: json['id'] as String,
      title: json['title'] as String,
    );
  }
}

