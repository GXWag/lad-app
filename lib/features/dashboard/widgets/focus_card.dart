import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/task_item.dart';
import '../../../core/utils/money.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/progress_ring.dart';
import '../../../widgets/surfaces.dart';

class FocusCard extends StatelessWidget {
  const FocusCard({
    required this.tasks,
    required this.doneToday,
    required this.totalToday,
    required this.onToggle,
    required this.onOpenTask,
    required this.onAddTask,
    required this.onOpenAll,
    required this.projectLabel,
    super.key,
  });

  final List<TaskItem> tasks;
  final int doneToday;
  final int totalToday;
  final ValueChanged<TaskItem> onToggle;
  final ValueChanged<TaskItem> onOpenTask;
  final VoidCallback onAddTask;
  final VoidCallback onOpenAll;
  final String Function(TaskItem) projectLabel;

  @override
  Widget build(BuildContext context) {
    final percent = totalToday <= 0 ? 0.0 : doneToday / totalToday;
    final visible = tasks.take(3).toList();

    return ClayCard(
      color: const Color(0xFFFFFBF5),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              ProgressRing(
                value: percent,
                size: 50,
                strokeWidth: 5,
                child: Text(
                  '${(percent * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 10.5,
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
                    const Text(
                      'Фокус дня',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$doneToday из $totalToday задач',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onAddTask,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.7),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            _EmptyFocus(onAddTask: onAddTask)
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _TaskRow(
                task: visible[i],
                project: projectLabel(visible[i]),
                onToggle: () {
                  HapticFeedback.lightImpact();
                  onToggle(visible[i]);
                },
                onOpen: () => onOpenTask(visible[i]),
              ),
            ],
          if (tasks.length > visible.length) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onOpenAll,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Ещё ${tasks.length - visible.length} задач',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyFocus extends StatelessWidget {
  const _EmptyFocus({required this.onAddTask});

  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const ClayIcon(asset: 'assets/icons/check_mark.png', size: 38),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'На сегодня задач нет',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Добавь одну — и день станет яснее.',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onAddTask,
            child: const Text(
              'Добавить',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.violet,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.project,
    required this.onToggle,
    required this.onOpen,
  });

  final TaskItem task;
  final String project;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (project.isNotEmpty) project,
      if (task.dueTime != null) task.dueTime!,
    ].join(' · ');

    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.72),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: onToggle,
              child: _TaskCheckbox(done: task.done),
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
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: task.done ? AppColors.inkMuted : AppColors.ink,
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
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (task.amountMinor != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: MoneyText(
                  formatMoney(task.amountMinor!),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              const SizedBox(width: 3),
            ],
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
      width: 22,
      height: 22,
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
                  color: AppColors.violet.withValues(alpha: 0.26),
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
