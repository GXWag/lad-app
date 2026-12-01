import 'package:material_ui/material_ui.dart';

import '../../../core/utils/money.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class StatsGrid extends StatelessWidget {
  const StatsGrid({
    required this.spentMinor,
    required this.incomeMinor,
    required this.tasksDone,
    required this.tasksTotal,
    required this.budgetPercent,
    required this.budgetRemainingMinor,
    super.key,
    this.spentDeltaPercent,
    this.incomeDeltaPercent,
    this.columns = 2,
  });

  final int spentMinor;
  final int incomeMinor;
  final int tasksDone;
  final int tasksTotal;
  final double budgetPercent;
  final int budgetRemainingMinor;
  final int? spentDeltaPercent;
  final int? incomeDeltaPercent;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final items = <_StatData>[
      _StatData(
        label: 'Потрачено',
        value: formatMoney(spentMinor),
        note: _deltaLabel(spentDeltaPercent) ?? 'за месяц',
        color: AppColors.peach,
        accent: AppColors.coralInk,
        asset: 'assets/icons/credit_card.png',
      ),
      _StatData(
        label: 'Доход',
        value: formatMoney(incomeMinor),
        note: _deltaLabel(incomeDeltaPercent) ?? 'за месяц',
        color: AppColors.mintTile,
        accent: AppColors.mintInk,
        asset: 'assets/icons/money_bag.png',
      ),
      _StatData(
        label: 'Задачи',
        value: '$tasksDone из $tasksTotal',
        note: 'сегодня',
        color: AppColors.butterTile,
        accent: const Color(0xFFAE7418),
        asset: 'assets/icons/check_mark.png',
      ),
      _StatData(
        label: 'Бюджет',
        value: budgetPercent <= 0 ? '—' : '${(budgetPercent * 100).round()}%',
        note: budgetPercent <= 0 ? 'задать' : formatMoney(budgetRemainingMinor),
        color: AppColors.lavender,
        accent: AppColors.violet,
        asset: 'assets/icons/bar_chart.png',
      ),
    ];

    final perRow = columns == 4 ? 4 : 2;
    final rows = <List<int>>[];
    for (var i = 0; i < items.length; i += perRow) {
      rows.add([
        for (var j = 0; j < perRow && i + j < items.length; j++) i + j,
      ]);
    }

    return Column(
      children: [
        for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) ...[
          if (rowIndex > 0) const SizedBox(height: 12),
          SizedBox(
            height: 112,
            child: Row(
              children: [
                for (var index = 0; index < rows[rowIndex].length; index++) ...[
                  if (index > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _StatTile(data: items[rows[rowIndex][index]]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  String? _deltaLabel(int? delta) {
    if (delta == null || delta == 0) return null;
    return '${delta > 0 ? '+' : '−'}${delta.abs()}%';
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: data.color,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClayIcon(asset: data.asset, size: 38),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Text(
                  data.note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: data.accent,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          MoneyText(
            data.value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            data.label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatData {
  const _StatData({
    required this.label,
    required this.value,
    required this.note,
    required this.color,
    required this.accent,
    required this.asset,
  });

  final String label;
  final String value;
  final String note;
  final Color color;
  final Color accent;
  final String asset;
}
