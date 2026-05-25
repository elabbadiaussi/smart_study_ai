class PomodoroSession {
  final String? id;
  final DateTime startedAt;
  final int durationMinutes;
  final String? subject;

  PomodoroSession({
    this.id,
    required this.startedAt,
    required this.durationMinutes,
    this.subject,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'durationMinutes': durationMinutes,
        'subject': subject,
      };

  factory PomodoroSession.fromMap(Map<dynamic, dynamic> map) {
    return PomodoroSession(
      id: map['id'] as String?,
      startedAt: DateTime.parse(map['startedAt'] as String),
      durationMinutes: map['durationMinutes'] as int,
      subject: map['subject'] as String?,
    );
  }
}