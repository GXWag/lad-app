import 'package:material_ui/material_ui.dart';

import '../../../core/app_scope.dart';
import '../../../core/models/task_item.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class UpcomingPayments extends StatelessWidget {
  const UpcomingPayments({
    required this.tasks,
    required this.onOpen,
    super.key,
  });

  final List<TaskItem> tasks;
  final ValueChanged<TaskItem> onOpen;

  static const _fallbackColors = [
    AppColors.peach,
    AppColors.skyTile,
    AppColors.lavender,
  ];

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final controller = AppScope.of(context);

    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        clipBehavior: Clip.none,
        physics: const BouncingScrollPhysics(),
        itemCount: tasks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final task = tasks[index];
          final project = controller.projectById(task.projectId);
          return _PaymentCard(
            task: task,
            color: _fallbackColors[index % _fallbackColors.length],
            icon: project?.icon ?? 'assets/icons/light_bulb.png',
            onTap: () => onOpen(task),
          );
        },
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.task,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final TaskItem task;
  final Color color;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = task.dueDate;
    final dateLabel = date == null
        ? 'без даты'
        : (date == todayKey() ? 'сегодня' : shortDate(date));

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 168,
        child: ClayCard(
          color: color,
          radius: 22,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClayIcon(asset: icon, size: 34),
                  const Spacer(),
                  Text(
                    dateLabel,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              MoneyText(
                formatMoney(task.amountMinor ?? 0),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
