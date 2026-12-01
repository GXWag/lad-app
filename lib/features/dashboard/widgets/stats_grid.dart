import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class StatsGrid extends StatelessWidget {
  const StatsGrid({super.key});

  static const _items = <_StatData>[
    _StatData(
      label: 'Потрачено',
      value: '32 780 ₽',
      note: '−8%',
      color: AppColors.peach,
      accent: AppColors.coralInk,
      asset: 'assets/icons/credit_card.png',
    ),
    _StatData(
      label: 'Доход',
      value: '85 000 ₽',
      note: '+12%',
      color: AppColors.mintTile,
      accent: AppColors.mintInk,
      asset: 'assets/icons/money_bag.png',
    ),
    _StatData(
      label: 'Задачи',
      value: '3 из 7',
      note: 'сегодня',
      color: AppColors.butterTile,
      accent: Color(0xFFAE7418),
      asset: 'assets/icons/check_mark.png',
    ),
    _StatData(
      label: 'Бюджет',
      value: '68%',
      note: '24 300 ₽',
      color: AppColors.lavender,
      accent: AppColors.violet,
      asset: 'assets/icons/bar_chart.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 112,
          child: Row(
            children: [
              Expanded(child: _StatTile(data: _items[0])),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(data: _items[1])),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 112,
          child: Row(
            children: [
              Expanded(child: _StatTile(data: _items[2])),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(data: _items[3])),
            ],
          ),
        ),
      ],
    );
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
