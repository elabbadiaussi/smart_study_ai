enum TaskPriority { low, medium, high }

extension TaskPriorityExt on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.high:
        return 'Haute';
      case TaskPriority.medium:
        return 'Moyenne';
      case TaskPriority.low:
        return 'Basse';
    }
  }

  int get colorValue {
    switch (this) {
      case TaskPriority.high:
        return 0xFFEF4444; // rouge
      case TaskPriority.medium:
        return 0xFFF59E0B; // orange
      case TaskPriority.low:
        return 0xFF10B981; // vert
    }
  }
}

class Task {
  final String? id;
  final String title;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? dueDate;
  final TaskPriority priority;

  Task({
    this.id,
    required this.title,
    this.isDone = false,
    required this.createdAt,
    this.dueDate,
    this.priority = TaskPriority.medium,
  });

  Task copyWith({
    String? id,
    String? title,
    bool? isDone,
    DateTime? createdAt,
    DateTime? dueDate,
    TaskPriority? priority,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isDone': isDone,
      'createdAt': createdAt.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'priority': priority.name,
    };
  }

  factory Task.fromMap(Map<dynamic, dynamic> map) {
    return Task(
      id: map['id'] as String?,
      title: map['title'] as String,
      isDone: map['isDone'] as bool? ?? false,
      createdAt: DateTime.parse(map['createdAt'] as String),
      dueDate: map['dueDate'] != null
          ? DateTime.parse(map['dueDate'] as String)
          : null,
      priority: TaskPriority.values.firstWhere(
        (p) => p.name == map['priority'],
        orElse: () => TaskPriority.medium,
      ),
    );
  }
}