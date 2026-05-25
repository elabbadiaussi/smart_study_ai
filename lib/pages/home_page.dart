import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import '../services/auth_service.dart';
import 'dashboard_page.dart';
import 'notes_page.dart';
import 'tasks_page.dart';
import 'chat_page.dart';
import 'profile_page.dart';
import 'pomodoro_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  void _goToTab(int i) => setState(() => _currentIndex = i);

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final scheme = Theme.of(context).colorScheme;

    final pages = [
      DashboardPage(
        onOpenChat: () => _goToTab(4),
        onOpenNotes: () => _goToTab(1),
        onOpenTasks: () => _goToTab(2),
      ),
      const NotesPage(),
      const TasksPage(),
      const PomodoroPage(),
      const ChatPage(),
    ];

    final titles = ['Accueil', 'Mes Notes', 'Mes Tâches', 'Pomodoro', 'Chat IA'];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 2,
        actions: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeService.themeNotifier,
            builder: (_, mode,_) {
              return IconButton(
                tooltip: 'Changer le thème',
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    mode == ThemeMode.dark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    key: ValueKey(mode),
                  ),
                ),
                onPressed: () => ThemeService.toggleTheme(),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primary,
                child: Text(
                  (user?.displayName?.isNotEmpty == true
                          ? user!.displayName![0]
                          : user?.email?[0] ?? '?')
                      .toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),

      // Transition en fondu entre les onglets (l'état est préservé par IndexedStack)
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: IndexedStack(
          key: ValueKey(_currentIndex),
          index: _currentIndex,
          children: pages,
        ),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _goToTab,
        elevation: 3,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.note_outlined),
            selectedIcon: Icon(Icons.note_rounded),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.task_outlined),
            selectedIcon: Icon(Icons.task_rounded),
            label: 'Tâches',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer_rounded),
            label: 'Pomodoro',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Chat IA',
          ),
        ],
      ),
    );
  }
}