import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/project.dart';
import '../../core/models/task_item.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/surfaces.dart';
import '../settings/settings_screen.dart';
import 'add_task_sheet.dart';

enum _TaskRange { today, week, all }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TaskRange _range = _TaskRange.today;
  String? _projectId;
  bool _showCompleted = false;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final today = todayKey();
    final allToday = controller.tasks.where((task) {
      return task.dueDate != null && task.dueDate!.compareTo(today) <= 0;
    }).toList();
    final doneToday = allToday.where((task) => task.done).length;
    final overdue = controller.tasks.where((task) => task.isOverdue).length;

    final filtered = _filteredTasks(controller.tasks);
    final active = filtered.where((task) => !task.done).toList();
    final completed = filtered.where((task) => task.done).toList()
      ..sort((a, b) {
        final aTime = a.completedAt ?? a.updatedAt;
        final bTime = b.completedAt ?? b.updatedAt;
        return bTime.compareTo(aTime);
      });

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, isDesktop),
        const SizedBox(height: 16),
        _TasksOverview(
          done: doneToday,
          total: allToday.length,
          overdue: overdue,
          onAdd: () => _addTask(context),
        ),
        const SizedBox(height: 16),
        _buildRangeFilters(),
        const SizedBox(height: 10),
        _buildProjectFilters(controller.activeProjects),
        const SizedBox(height: 18),
        if (active.isEmpty && completed.isEmpty)
          _EmptyTasks(onAdd: () => _addTask(context))
        else ...[
          if (active.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.mintTile.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.72),
                  width: 1,
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 22,
                    color: AppColors.mintInk,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Всё выполнено. Можно выдохнуть.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mintInk,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._buildTaskGroups(context, active),
          if (completed.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Выполнено · ${completed.length}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      setState(() => _showCompleted = !_showCompleted),
                  child: Text(
                    _showCompleted ? 'Скрыть' : 'Показать',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.violet,
                    ),
                  ),
                ),
              ],
            ),
            if (_showCompleted)
              _TaskGroupCard(
                tasks: completed,
                onToggle: (task) => _toggleTask(context, task),
                onOpen: (task) => _editTask(context, task),
                completed: true,
              ),
          ],
        ],
      ],
    );

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 20,
        isDesktop ? 28 : 10,
        isDesktop ? 28 : 20,
        isDesktop ? 36 : 140,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: content,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDesktop) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Задачи',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Фокус, сроки и маленькие шаги',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        _HeaderIconButton(
          icon: Icons.settings_rounded,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          ),
        ),
        const SizedBox(width: 8),
        _AddTaskButton(expanded: isDesktop, onTap: () => _addTask(context)),
      ],
    );
  }

  Widget _buildRangeFilters() {
    const options = [
      (_TaskRange.today, 'Сегодня'),
      (_TaskRange.week, 'Неделя'),
      (_TaskRange.all, 'Все'),
    ];
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          _FilterChip(
            label: options[i].$2,
            selected: _range == options[i].$1,
            onTap: () => setState(() {
              _range = options[i].$1;
              if (_range == _TaskRange.today) _showCompleted = false;
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildProjectFilters(List<Project> projects) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ProjectFilterChip(
            label: 'Все проекты',
            icon: 'assets/icons/check_mark.png',
            selected: _projectId == null,
            onTap: () => setState(() => _projectId = null),
          ),
          for (final project in projects) ...[
            const SizedBox(width: 8),
            _ProjectFilterChip(
              label: project.name,
              icon: project.icon,
              selected: _projectId == project.id,
              onTap: () => setState(() => _projectId = project.id),
            ),
          ],
        ],
      ),
    );
  }

  List<TaskItem> _filteredTasks(List<TaskItem> source) {
    final now = DateTime.now();
    final today = dateOnly(now);
    final endOfWeek = startOfWeek(today).add(const Duration(days: 7));
    return source.where((task) {
      if (_projectId != null && task.projectId != _projectId) return false;
      final due = parseDateKey(task.dueDate);
      switch (_range) {
        case _TaskRange.today:
          return due != null && !due.isAfter(today);
        case _TaskRange.week:
          return due != null && due.isBefore(endOfWeek);
        case _TaskRange.all:
          return true;
      }
    }).toList();
  }

  List<Widget> _buildTaskGroups(BuildContext context, List<TaskItem> tasks) {
    final today = todayKey();
    final tomorrow = dateKey(DateTime.now().add(const Duration(days: 1)));
    final overdue = <TaskItem>[];
    final todayTasks = <TaskItem>[];
    final tomorrowTasks = <TaskItem>[];
    final future = <String, List<TaskItem>>{};
    final noDate = <TaskItem>[];

    for (final task in tasks) {
      final due = task.dueDate;
      if (due == null) {
        noDate.add(task);
      } else if (due.compareTo(today) < 0) {
        overdue.add(task);
      } else if (due == today) {
        todayTasks.add(task);
      } else if (due == tomorrow) {
        tomorrowTasks.add(task);
      } else {
        future.putIfAbsent(due, () => []).add(task);
      }
    }

    void sortByTime(List<TaskItem> list) {
      list.sort((a, b) {
        final byTime = (a.dueTime ?? '23:59').compareTo(b.dueTime ?? '23:59');
        if (byTime != 0) return byTime;
        return taskPriorityToDb(b.priority) - taskPriorityToDb(a.priority);
      });
    }

    sortByTime(overdue);
    sortByTime(todayTasks);
    sortByTime(tomorrowTasks);
    for (final list in future.values) {
      sortByTime(list);
    }
    sortByTime(noDate);

    final groups = <Widget>[];
    if (overdue.isNotEmpty) {
      groups.add(
        _TaskGroup(
          title: 'Просрочено',
          color: AppColors.coralInk,
          tasks: overdue,
          onToggle: (task) => _toggleTask(context, task),
          onOpen: (task) => _editTask(context, task),
        ),
      );
    }
    if (todayTasks.isNotEmpty) {
      groups.add(
        _TaskGroup(
          title: 'Сегодня',
          color: AppColors.ink,
          tasks: todayTasks,
          onToggle: (task) => _toggleTask(context, task),
          onOpen: (task) => _editTask(context, task),
        ),
      );
    }
    if (tomorrowTasks.isNotEmpty) {
      groups.add(
        _TaskGroup(
          title: 'Завтра',
          color: AppColors.ink,
          tasks: tomorrowTasks,
          onToggle: (task) => _toggleTask(context, task),
          onOpen: (task) => _editTask(context, task),
        ),
      );
    }
    final futureDates = future.keys.toList()..sort();
    for (final date in futureDates) {
      groups.add(
        _TaskGroup(
          title: shortDateWithWeekday(date),
          color: AppColors.ink,
          tasks: future[date]!,
          onToggle: (task) => _toggleTask(context, task),
          onOpen: (task) => _editTask(context, task),
        ),
      );
    }
    if (noDate.isNotEmpty) {
      groups.add(
        _TaskGroup(
          title: 'Без даты',
          color: AppColors.inkMuted,
          tasks: noDate,
          onToggle: (task) => _toggleTask(context, task),
          onOpen: (task) => _editTask(context, task),
        ),
      );
    }
    return groups;
  }

  Future<void> _toggleTask(BuildContext context, TaskItem task) async {
    HapticFeedback.lightImpact();
    await AppScope.of(context).toggleTask(task);
  }

  Future<void> _addTask(BuildContext context) async {
    final initialDate = _range == _TaskRange.today ? DateTime.now() : null;
    await openTaskSheet(
      context,
      initialDate: initialDate,
      initialProjectId: _projectId,
    );
  }

  Future<void> _editTask(BuildContext context, TaskItem task) async {
    await openTaskSheet(context, task: task);
  }
}

class _TasksOverview extends StatelessWidget {
  const _TasksOverview({
    required this.done,
    required this.total,
    required this.overdue,
    required this.onAdd,
  });

  final int done;
  final int total;
  final int overdue;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final progress = total <= 0 ? 0.0 : done / total;
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ProgressRing(
            value: progress,
            size: 52,
            strokeWidth: 5,
            child: Text(
              '${(progress * 100).round()}%',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.violet,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total == 0
                      ? 'На сегодня свободно'
                      : 'Сегодня $done из $total',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (overdue > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.peach,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Просрочено: $overdue',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.coralInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    const Expanded(
                      child: Text(
                        'Маленькие шаги складываются в день.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.violet.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 19,
                color: AppColors.violet,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskGroup extends StatelessWidget {
  const _TaskGroup({
    required this.title,
    required this.color,
    required this.tasks,
    required this.onToggle,
    required this.onOpen,
  });

  final String title;
  final Color color;
  final List<TaskItem> tasks;
  final ValueChanged<TaskItem> onToggle;
  final ValueChanged<TaskItem> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
            child: Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${tasks.length}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          _TaskGroupCard(tasks: tasks, onToggle: onToggle, onOpen: onOpen),
        ],
      ),
    );
  }
}

class _TaskGroupCard extends StatelessWidget {
  const _TaskGroupCard({
    required this.tasks,
    required this.onToggle,
    required this.onOpen,
    this.completed = false,
  });

  final List<TaskItem> tasks;
  final ValueChanged<TaskItem> onToggle;
  final ValueChanged<TaskItem> onOpen;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: completed ? 0.38 : 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.divider,
                indent: 54,
                endIndent: 12,
              ),
            _TaskTile(
              task: tasks[i],
              projectName:
                  controller.projectById(tasks[i].projectId)?.name ?? '',
              completed: completed || tasks[i].done,
              onToggle: () => onToggle(tasks[i]),
              onOpen: () => onOpen(tasks[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.projectName,
    required this.completed,
    required this.onToggle,
    required this.onOpen,
  });

  final TaskItem task;
  final String projectName;
  final bool completed;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (projectName.isNotEmpty) projectName,
      if (task.dueTime != null) task.dueTime!,
    ].join(' · ');

    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            GestureDetector(
              onTap: onToggle,
              child: _TaskCheckbox(done: completed),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: completed ? AppColors.inkMuted : AppColors.ink,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (task.priority == TaskPriority.high && !completed)
              const Padding(
                padding: EdgeInsets.only(right: 5),
                child: Icon(
                  Icons.priority_high_rounded,
                  size: 16,
                  color: AppColors.coral,
                ),
              ),
            if (task.amountMinor != null)
              MoneyText(
                formatMoney(task.amountMinor!),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: AppColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskCheckbox extends StatelessWidget {
  const _TaskCheckbox({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 23,
      height: 23,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: done ? AppGradients.primary : null,
        color: done ? null : AppColors.white.withValues(alpha: 0.72),
        border: done
            ? null
            : Border.all(
                color: AppColors.inkMuted.withValues(alpha: 0.35),
                width: 1.3,
              ),
        boxShadow: done
            ? [
                BoxShadow(
                  color: AppColors.violet.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.white)
          : null,
    );
  }
}

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.7),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          const ClayIcon(asset: 'assets/icons/check_mark.png', size: 48),
          const SizedBox(height: 10),
          const Text(
            'Пока пусто',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Добавь задачу на сегодня или на потом.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Добавить задачу'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.violet,
              textStyle: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.violet
              : AppColors.white.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.violet
                : AppColors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.white : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _ProjectFilterChip extends StatelessWidget {
  const _ProjectFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.lavender
              : AppColors.white.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.violet.withValues(alpha: 0.35)
                : AppColors.white.withValues(alpha: 0.68),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(icon, width: 18, height: 18),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.violet : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.75),
            width: 1,
          ),
        ),
        child: Icon(icon, size: 19, color: AppColors.inkSoft),
      ),
    );
  }
}

class _AddTaskButton extends StatelessWidget {
  const _AddTaskButton({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('add-task'),
      onTap: onTap,
      child: Container(
        height: 42,
        width: expanded ? null : 42,
        padding: EdgeInsets.symmetric(horizontal: expanded ? 14 : 0),
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(15),
          boxShadow: AppShadows.fab,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, size: 20, color: AppColors.white),
            if (expanded) ...[
              const SizedBox(width: 6),
              const Text(
                'Добавить',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
