import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/progress_ring.dart';
import '../../../widgets/surfaces.dart';

class FocusCard extends StatelessWidget {
  const FocusCard({super.key});

  static const _tasks = <_TaskData>[
    _TaskData(title: 'Созвон с командой', time: '10:00', done: true),
    _TaskData(title: 'Оплатить интернет', time: '12:30', amount: '900 ₽'),
    _TaskData(title: 'Купить продукты', time: '18:00', amount: '2 500 ₽'),
  ];

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              const ProgressRing(
                value: 0.43,
                size: 50,
                strokeWidth: 5,
                child: Text(
                  '43%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.violet,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Фокус дня',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      '3 из 7 задач',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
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
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: AppColors.violet,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _tasks.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _TaskRow(data: _tasks[i]),
          ],
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.data});

  final _TaskData data;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          _TaskCheckbox(done: data.done),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: data.done ? AppColors.inkMuted : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  data.time,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (data.amount != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(8),
              ),
              child: MoneyText(
                data.amount!,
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

class _TaskData {
  const _TaskData({
    required this.title,
    required this.time,
    this.amount,
    this.done = false,
  });

  final String title;
  final String time;
  final String? amount;
  final bool done;
}
