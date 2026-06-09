class TodoItem {
  int? id;
  String title;
  String? description;
  bool isDone;
  DateTime createdAt;

  TodoItem({
    this.id,
    required this.title,
    this.description,
    this.isDone = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'isDone': isDone ? 1 : 0,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TodoItem.fromMap(Map<String, dynamic> map) => TodoItem(
    id: map['id'],
    title: map['title'],
    description: map['description'],
    isDone: map['isDone'] == 1,
    createdAt: DateTime.parse(map['createdAt']),
  );
}
