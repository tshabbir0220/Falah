class BlockTask {
  const BlockTask({
    required this.id,
    required this.title,
    required this.isDone,
  });

  final String id;
  final String title;
  final bool isDone;

  BlockTask copyWith({String? title, bool? isDone}) {
    return BlockTask(
      id: id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'isDone': isDone};

  static BlockTask fromJson(Map<String, dynamic> json) {
    return BlockTask(
      id: json['id'] as String,
      title: json['title'] as String,
      isDone: json['isDone'] as bool? ?? false,
    );
  }
}

