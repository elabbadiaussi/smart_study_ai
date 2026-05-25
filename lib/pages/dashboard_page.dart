import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/note.dart';
import '../models/task.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../pages/location_card.dart';
class DashboardPage extends StatelessWidget {
  final VoidCallback? onOpenChat;
  final VoidCallback? onOpenNotes;
  final VoidCallback? onOpenTasks;

  const DashboardPage({
    super.key,
    this.onOpenChat,
    this.onOpenNotes,
    this.onOpenTasks,
  });

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bonjour';
    if (hour < 18) return 'Bon après-midi';
    return 'Bonsoir';
  }

  String _getEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '☀️';
    if (hour < 18) return '🌤';
    return '🌙';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final scheme = Theme.of(context).colorScheme;
    final displayName = user?.displayName ?? user?.email?.split('@').first ?? 'Étudiant';

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Note>>(
          stream: DatabaseHelper.instance.notesStream(),
          builder: (context, notesSnap) {
            return StreamBuilder<List<Task>>(
              stream: DatabaseHelper.instance.tasksStream(),
              builder: (context, tasksSnap) {
                final notes = notesSnap.data ?? [];
                final tasks = tasksSnap.data ?? [];
                final tasksDone = tasks.where((t) => t.isDone).length;
                final tasksPending = tasks.where((t) => !t.isDone).length;
                final percentDone = tasks.isEmpty
                    ? 0
                    : ((tasksDone / tasks.length) * 100).round();

                // Tâches d'aujourd'hui
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final todayTasks = tasks.where((t) {
                  if (t.dueDate == null) return false;
                  final d =
                      DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
                  return d == today && !t.isDone;
                }).toList();

                final recentNotes = notes.take(3).toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 👋 Salutation
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_getGreeting()} ${_getEmoji()}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  displayName,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Que veux-tu apprendre aujourd\'hui ?',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: scheme.primaryContainer,
                            child: Text(
                              displayName[0].toUpperCase(),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 📊 Statistiques
                      Row(
                        children: [
                          _statCard(
                            context,
                            icon: Icons.note_rounded,
                            value: '${notes.length}',
                            label: 'Notes',
                            color: const Color(0xFF6366F1),
                            onTap: onOpenNotes,
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            context,
                            icon: Icons.pending_actions_rounded,
                            value: '$tasksPending',
                            label: 'À faire',
                            color: const Color(0xFFF59E0B),
                            onTap: onOpenTasks,
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            context,
                            icon: Icons.check_circle_rounded,
                            value: '$percentDone%',
                            label: 'Terminé',
                            color: const Color(0xFF10B981),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // ✨ Carte Chat IA
                      _chatCard(context),
                      const SizedBox(height: 24),

                      // 📍 Carte Géolocalisation
                      const LocationCard(),
                      const SizedBox(height: 24),

                      // 📅 Tâches d'aujourd'hui
                      Row(
                        children: [
                          const Icon(Icons.today_rounded, size: 22),
                          const SizedBox(width: 8),
                          const Text(
                            'Aujourd\'hui',
                            style: TextStyle(
                                fontSize: 19, fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          if (todayTasks.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${todayTasks.length}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (todayTasks.isEmpty)
                        _emptyCard(
                          icon: Icons.celebration_rounded,
                          text: 'Aucune tâche pour aujourd\'hui ! 🎉',
                        )
                      else
                        ...todayTasks.map((t) => _taskMini(context, t)),

                      const SizedBox(height: 24),

                      // 📝 Notes récentes
                      Row(
                        children: const [
                          Icon(Icons.history_rounded, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Notes récentes',
                            style: TextStyle(
                                fontSize: 19, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (recentNotes.isEmpty)
                        _emptyCard(
                          icon: Icons.note_add_rounded,
                          text: 'Aucune note pour l\'instant.\nCrée ta première !',
                        )
                      else
                        ...recentNotes.map((n) => _noteMini(context, n)),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: color.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chatCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onOpenChat,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [scheme.primary, scheme.tertiary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.auto_awesome,
                  color: Colors.white, size: 30),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discute avec l\'IA ✨',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Pose tes questions, résume tes cours...',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 36, color: Colors.grey),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskMini(BuildContext context, Task task) {
    final priorityColor = Color(task.priority.colorValue);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: priorityColor, width: 4)),
      ),
      child: Row(
        children: [
          Icon(Icons.circle_outlined, color: priorityColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              task.title,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: priorityColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              task.priority.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: priorityColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noteMini(BuildContext context, Note note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color(note.colorValue),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
if (note.tags.isNotEmpty)
  Text(
    note.tags.take(2).join(' · '),
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
  ),
              const Spacer(),
              Text(
                DateFormat('dd/MM').format(note.createdAt),
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            note.title,
            style:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          if (note.content.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note.content,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ],
        ],
      ),
    );
  }
}