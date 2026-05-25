import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/task.dart';
import '../services/database_helper.dart';

enum TaskView { list, calendar }
enum TaskFilter { all, today, week, done }

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});
  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  TaskView _view = TaskView.list;
  TaskFilter _filter = TaskFilter.all;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  List<Task> _applyFilter(List<Task> all) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekEnd = today.add(const Duration(days: 7));

    switch (_filter) {
      case TaskFilter.all:
        return all;
      case TaskFilter.today:
        return all.where((t) {
          if (t.dueDate == null) return false;
          final d =
              DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
          return d == today;
        }).toList();
      case TaskFilter.week:
        return all.where((t) {
          if (t.dueDate == null) return false;
          return t.dueDate!
                  .isAfter(today.subtract(const Duration(seconds: 1))) &&
              t.dueDate!.isBefore(weekEnd);
        }).toList();
      case TaskFilter.done:
        return all.where((t) => t.isDone).toList();
    }
  }

  List<Task> _tasksForDay(List<Task> all, DateTime day) {
    return all.where((t) {
      if (t.dueDate == null) return false;
      return isSameDay(t.dueDate, day);
    }).toList();
  }

  Future<void> _addTaskDialog([DateTime? initialDate]) async {
    final controller = TextEditingController();
    DateTime? dueDate = initialDate;
    TaskPriority priority = TaskPriority.medium;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nouvelle tâche'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Que dois-tu faire ?',
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Priorité',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: TaskPriority.values.map((p) {
                    return ChoiceChip(
                      label: Text(p.label),
                      selected: priority == p,
                      selectedColor:
                          Color(p.colorValue).withValues(alpha: 0.3),
                      onSelected: (_) =>
                          setDialogState(() => priority = p),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      dueDate == null
                          ? 'Aucune date'
                          : DateFormat('dd/MM/yyyy').format(dueDate!),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dueDate ?? DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => dueDate = picked);
                        }
                      },
                      child: const Text('Choisir'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                if (controller.text.trim().isEmpty) return;
                await DatabaseHelper.instance.createTask(
                  Task(
                    title: controller.text.trim(),
                    createdAt: DateTime.now(),
                    dueDate: dueDate,
                    priority: priority,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Task>>(
        stream: DatabaseHelper.instance.tasksStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allTasks = snapshot.data ?? [];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SegmentedButton<TaskView>(
                  segments: const [
                    ButtonSegment(
                      value: TaskView.list,
                      label: Text('Liste'),
                      icon: Icon(Icons.list_rounded),
                    ),
                    ButtonSegment(
                      value: TaskView.calendar,
                      label: Text('Calendrier'),
                      icon: Icon(Icons.calendar_month_rounded),
                    ),
                  ],
                  selected: {_view},
                  onSelectionChanged: (s) =>
                      setState(() => _view = s.first),
                ),
              ),
              Expanded(
                child: _view == TaskView.list
                    ? _buildListView(allTasks)
                    : _buildCalendarView(allTasks),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'tasks_fab',
        onPressed: () => _addTaskDialog(_selectedDay),
        child: const Icon(Icons.add),
      ),
    );
  }

  // ==================== VUE LISTE ====================
  Widget _buildListView(List<Task> allTasks) {
    final filtered = _applyFilter(allTasks);
    final scheme = Theme.of(context).colorScheme;
    final doneWeek = allTasks
        .where((t) =>
            t.isDone &&
            t.createdAt.isAfter(DateTime.now().subtract(const Duration(days: 7))))
        .length;
    final pending = allTasks.where((t) => !t.isDone).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, scheme.tertiary],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _statBox('$doneWeek', 'Faites\ncette semaine'),
                _divider(),
                _statBox('$pending', 'En cours'),
                _divider(),
                _statBox('${allTasks.length}', 'Total'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _filterChip(TaskFilter.all, 'Toutes', Icons.list_alt),
              _filterChip(TaskFilter.today, 'Aujourd\'hui', Icons.today),
              _filterChip(
                  TaskFilter.week, 'Cette semaine', Icons.date_range),
              _filterChip(TaskFilter.done, 'Terminées', Icons.check_circle),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.task_alt,
                          size: 80, color: scheme.outline),
                      const SizedBox(height: 16),
                      Text(
                        'Aucune tâche dans ce filtre',
                        style:
                            TextStyle(fontSize: 16, color: scheme.outline),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) =>
                      _TaskTile(task: filtered[i]),
                ),
        ),
      ],
    );
  }

  // ==================== VUE CALENDRIER ====================
  Widget _buildCalendarView(List<Task> allTasks) {
    final scheme = Theme.of(context).colorScheme;
    final selectedDayTasks = _selectedDay == null
        ? _tasksForDay(allTasks, _focusedDay)
        : _tasksForDay(allTasks, _selectedDay!);

    return Column(
      children: [
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          child: TableCalendar<Task>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            locale: 'fr_FR',
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDay = selected;
                _focusedDay = focused;
              });
            },
            onPageChanged: (focused) => _focusedDay = focused,
            eventLoader: (day) => _tasksForDay(allTasks, day),
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
              selectedDecoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              markerSize: 6,
              markersMaxCount: 3,
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return null;
                return Positioned(
                  bottom: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: events.take(3).map((task) {
                      return Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(task.priority.colorValue),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(Icons.event, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                _selectedDay == null
                    ? 'Aujourd\'hui'
                    : DateFormat('EEEE d MMMM', 'fr_FR').format(_selectedDay!),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (selectedDayTasks.isNotEmpty)
                Text(
                  '${selectedDayTasks.length} tâche${selectedDayTasks.length > 1 ? 's' : ''}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        Expanded(
          child: selectedDayTasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.free_breakfast_outlined,
                          size: 64, color: scheme.outline),
                      const SizedBox(height: 12),
                      Text(
                        'Aucune tâche ce jour-là',
                        style:
                            TextStyle(fontSize: 14, color: scheme.outline),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                  itemCount: selectedDayTasks.length,
                  itemBuilder: (_, i) =>
                      _TaskTile(task: selectedDayTasks[i]),
                ),
        ),
      ],
    );
  }

  Widget _statBox(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              )),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 11, color: Colors.white.withValues(alpha: 0.9)),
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

  Widget _filterChip(TaskFilter f, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        selected: _filter == f,
        onSelected: (_) => setState(() => _filter = f),
      ),
    );
  }
}

// ==================== TUILE TÂCHE ====================
class _TaskTile extends StatelessWidget {
  final Task task;
  const _TaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
    final priorityColor = Color(task.priority.colorValue);
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          border:
              Border(left: BorderSide(color: priorityColor, width: 5)),
        ),
        child: ListTile(
          leading: Checkbox(
            value: task.isDone,
            onChanged: (_) async {
              await DatabaseHelper.instance.updateTask(
                task.copyWith(isDone: !task.isDone),
              );
            },
          ),
          title: Text(
            task.title,
            style: TextStyle(
              decoration:
                  task.isDone ? TextDecoration.lineThrough : null,
              color: task.isDone ? Colors.grey : null,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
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
                  if (task.dueDate != null) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.calendar_today,
                        size: 12, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('dd/MM/yyyy').format(task.dueDate!),
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () =>
                DatabaseHelper.instance.deleteTask(task.id!),
          ),
        ),
      ),
    );
  }
}