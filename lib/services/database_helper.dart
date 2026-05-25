import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'auth_service.dart';
import '../models/note.dart';
import '../models/task.dart';
import '../models/pomodoro_session.dart';
import 'notification_service.dart';
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  static final FirebaseDatabase _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        'https://smart-study-ai-fd9da-default-rtdb.europe-west1.firebasedatabase.app',
  );

  // Chemin spécifique à l'utilisateur connecté
  DatabaseReference get _userRoot {
    final uid = AuthService.currentUser?.uid;
    if (uid == null) {
      throw Exception('Utilisateur non connecté');
    }
    return _db.ref('users/$uid');
  }

  DatabaseReference get _notesRef => _userRoot.child('notes');
  DatabaseReference get _tasksRef => _userRoot.child('tasks');

  // ============ NOTES ============
  Future<void> createNote(Note note) async {
    final newRef = _notesRef.push();
    final newNote = Note(
      id: newRef.key,
      title: note.title,
      content: note.content,
      createdAt: note.createdAt,
    );
    await newRef.set(newNote.toMap());
  }

  Stream<List<Note>> notesStream() {
    return _notesRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return <Note>[];
      }
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      final notes = data.entries.map((e) {
        return Note.fromMap(Map<String, dynamic>.from(e.value as Map));
      }).toList();
      notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notes;
    });
  }

  Future<void> updateNote(Note note) async {
    if (note.id == null) return;
    await _notesRef.child(note.id!).set(note.toMap());
  }

  Future<void> deleteNote(String id) async {
    await _notesRef.child(id).remove();
  }


// ============ POMODORO ============
  DatabaseReference get _pomodoroRef => _userRoot.child('pomodoro');

  Future<void> createPomodoroSession(PomodoroSession session) async {
    final newRef = _pomodoroRef.push();
    final newSession = PomodoroSession(
      id: newRef.key,
      startedAt: session.startedAt,
      durationMinutes: session.durationMinutes,
      subject: session.subject,
    );
    await newRef.set(newSession.toMap());
  }

  Stream<List<PomodoroSession>> pomodoroStream() {
    return _pomodoroRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return <PomodoroSession>[];
      }
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      final sessions = data.entries.map((e) {
        return PomodoroSession.fromMap(
            Map<String, dynamic>.from(e.value as Map));
      }).toList();
      sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return sessions;
    });
  }
  // ============ TASKS ============

  Stream<List<Task>> tasksStream() {
    return _tasksRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return <Task>[];
      }
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      final tasks = data.entries.map((e) {
        return Task.fromMap(Map<String, dynamic>.from(e.value as Map));
      }).toList();
      tasks.sort((a, b) {
        if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
        return b.createdAt.compareTo(a.createdAt);
      });
      return tasks;
    });
  }
Future<void> createTask(Task task) async {
    final newRef = _tasksRef.push();
    final newTask = task.copyWith(id: newRef.key);
    await newRef.set(newTask.toMap());

    // 🔔 Programmer un rappel si la tâche a une date
    if (newTask.dueDate != null && newTask.id != null) {
      await NotificationService.scheduleTaskReminder(
        taskId: newTask.id!,
        title: newTask.title,
        dueDate: newTask.dueDate!,
        important: newTask.priority == TaskPriority.high, // 🔴 bonus
      );
    }
  }

  Future<void> updateTask(Task task) async {
    if (task.id == null) return;
    await _tasksRef.child(task.id!).set(task.toMap());

    // 🔔 On annule l'ancien rappel et on reprogramme (sauf si terminée)
    await NotificationService.cancelTaskReminder(task.id!);
    if (task.dueDate != null && !task.isDone) {
      await NotificationService.scheduleTaskReminder(
        taskId: task.id!,
        title: task.title,
        dueDate: task.dueDate!,
        important: task.priority == TaskPriority.high,
      );
    }
  }

  Future<void> deleteTask(String id) async {
    await _tasksRef.child(id).remove();
    await NotificationService.cancelTaskReminder(id); // 🔔 annuler le rappel
  }
}