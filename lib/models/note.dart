
class Note {
  final String? id;
  final String title;
  final String content;
  final DateTime createdAt;
  final List<String> tags;
  final int colorValue;

  Note({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.tags = const [],
    this.colorValue = 0xFFFFFFFF,
  });

  Note copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    List<String>? tags,
    int? colorValue,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      tags: tags ?? this.tags,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'tags': tags,
      'colorValue': colorValue,
    };
  }

  factory Note.fromMap(Map<dynamic, dynamic> map) {
    // Compatibilité : ancien champ 'category' converti en tag
    List<String> parsedTags = [];
    if (map['tags'] != null) {
      parsedTags =
          (map['tags'] as List).map((e) => e.toString()).toList();
    } else if (map['category'] != null) {
      parsedTags = [map['category'] as String];
    }

    return Note(
      id: map['id'] as String?,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      tags: parsedTags,
      colorValue: (map['colorValue'] as int?) ?? 0xFFFFFFFF,
    );
  }
}

class NoteColors {
  static const List<int> palette = [
    0xFFFFFFFF,
    0xFFFFF59D,
    0xFFF8BBD0,
    0xFFB3E5FC,
    0xFFC8E6C9,
    0xFFE1BEE7,
    0xFFFFE0B2,
  ];
}

/// Tags suggérés au démarrage (l'utilisateur peut en créer d'autres)
class SuggestedTags {
  static const List<String> defaults = [
    'Examen',
    'Important',
    'À revoir',
    'Cours',
    'TD',
    'Maths',
    'Physique',
    'Histoire',
    'Langues',
    'Informatique',
  ];
}