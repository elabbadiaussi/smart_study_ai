import 'dart:async';
import 'package:flutter/material.dart';
import '../models/pomodoro_session.dart';
import '../services/database_helper.dart';

enum TimerMode { study, shortBreak }
enum TimerState { idle, running, paused }

class PomodoroPage extends StatefulWidget {
  const PomodoroPage({super.key});
  @override
  State<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends State<PomodoroPage> {
  static const int studyMinutes = 25;
  static const int breakMinutes = 5;

  TimerMode _mode = TimerMode.study;
  TimerState _state = TimerState.idle;
  Timer? _timer;
  int _secondsLeft = studyMinutes * 60;
  int _totalSeconds = studyMinutes * 60;
  final _subjectController = TextEditingController();

  @override
  void dispose() {
    _timer?.cancel();
    _subjectController.dispose();
    super.dispose();
  }

  void _start() {
    setState(() => _state = TimerState.running);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _onTimerComplete();
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _state = TimerState.paused);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _state = TimerState.idle;
      _secondsLeft = _totalSeconds;
    });
  }

  void _switchMode(TimerMode mode) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _state = TimerState.idle;
      _totalSeconds = (mode == TimerMode.study ? studyMinutes : breakMinutes) * 60;
      _secondsLeft = _totalSeconds;
    });
  }

  Future<void> _onTimerComplete() async {
    _timer?.cancel();

    // Enregistrer la session si c'était une session d'étude
    if (_mode == TimerMode.study) {
      try {
        await DatabaseHelper.instance.createPomodoroSession(
          PomodoroSession(
            startedAt: DateTime.now()
                .subtract(Duration(seconds: _totalSeconds)),
            durationMinutes: studyMinutes,
            subject: _subjectController.text.trim().isEmpty
                ? null
                : _subjectController.text.trim(),
          ),
        );
      } catch (e) {
        debugPrint('Erreur sauvegarde Pomodoro : $e');
      }
    }

    if (!mounted) return;

    // Dialog de fin
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Text(_mode == TimerMode.study ? '🎉' : '🔥',
                style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 8),
            Text(_mode == TimerMode.study
                ? 'Session terminée !'
                : 'Pause terminée !'),
          ],
        ),
        content: Text(_mode == TimerMode.study
            ? 'Bravo ! Tu as étudié 25 minutes. Une petite pause ?'
            : 'Prêt à reprendre une session d\'étude ?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _reset();
            },
            child: const Text('Plus tard'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _switchMode(
                _mode == TimerMode.study ? TimerMode.shortBreak : TimerMode.study,
              );
              _start();
            },
            child: Text(
                _mode == TimerMode.study ? 'Pause 5min ☕' : 'Étudier 25min 📖'),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = 1 - (_secondsLeft / _totalSeconds);
    final isStudy = _mode == TimerMode.study;
    final mainColor = isStudy ? scheme.primary : const Color(0xFF10B981);

    return Scaffold(
      body: StreamBuilder<List<PomodoroSession>>(
        stream: DatabaseHelper.instance.pomodoroStream(),
        builder: (context, snapshot) {
          final allSessions = snapshot.data ?? [];
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final todaySessions = allSessions
              .where((s) =>
                  s.startedAt.isAfter(today) ||
                  s.startedAt.isAtSameMomentAs(today))
              .toList();
          final todayMinutes = todaySessions.fold<int>(
              0, (sum, s) => sum + s.durationMinutes);

          final weekAgo = now.subtract(const Duration(days: 7));
          final weekSessions =
              allSessions.where((s) => s.startedAt.isAfter(weekAgo)).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            child: Column(
              children: [
                // 📊 Stats
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [scheme.primary, scheme.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      _statBox('${todaySessions.length}',
                          'Sessions\naujourd\'hui'),
                      _divider(),
                      _statBox('${todayMinutes}min', 'Temps\nd\'étude'),
                      _divider(),
                      _statBox('$weekSessions', 'Cette\nsemaine'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 🎯 Sélecteur de mode
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      _modeButton(TimerMode.study, '📖 Étude'),
                      _modeButton(TimerMode.shortBreak, '☕ Pause'),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // 📚 Sujet
                TextField(
                  controller: _subjectController,
                  enabled: _state == TimerState.idle,
                  decoration: InputDecoration(
                    hintText: 'Sujet d\'étude (ex: Maths, Physique...)',
                    prefixIcon: const Icon(Icons.book_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // ⭕ Timer circulaire
                SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 260,
                        height: 260,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 14,
                          backgroundColor: mainColor.withValues(alpha: 0.15),
                          valueColor: AlwaysStoppedAnimation(mainColor),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isStudy ? 'ÉTUDE 📖' : 'PAUSE ☕',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: mainColor,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatTime(_secondsLeft),
                            style: const TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            _state == TimerState.running
                                ? 'En cours...'
                                : _state == TimerState.paused
                                    ? 'En pause'
                                    : 'Prêt',
                            style: TextStyle(
                                fontSize: 14, color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // 🎮 Boutons
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filled(
                      iconSize: 32,
                      onPressed: _reset,
                      style: IconButton.styleFrom(
                        backgroundColor: scheme.surfaceContainerHighest,
                        foregroundColor: scheme.onSurface,
                        padding: const EdgeInsets.all(16),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [mainColor, mainColor.withValues(alpha: 0.7)],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        iconSize: 48,
                        padding: const EdgeInsets.all(20),
                        onPressed:
                            _state == TimerState.running ? _pause : _start,
                        icon: Icon(
                          _state == TimerState.running
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const SizedBox(width: 64), // placeholder pour équilibrer
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _modeButton(TimerMode mode, String label) {
    final selected = _mode == mode;
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        onTap: _state == TimerState.idle ? () => _switchMode(mode) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : scheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _statBox(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 40,
        color: Colors.white.withValues(alpha: 0.3),
      );
}