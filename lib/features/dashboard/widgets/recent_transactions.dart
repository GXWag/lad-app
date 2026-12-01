import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class RecentTransactions extends StatelessWidget {
  const RecentTransactions({super.key});

  static const _items = <_TransactionData>[
    _TransactionData(
      title: 'Продукты',
      subtitle: 'Сегодня, 14:20',
      amount: '−2 480 ₽',
      color: AppColors.peach,
      asset: 'assets/icons/shopping_cart.png',
      positive: false,
    ),
    _TransactionData(
      title: 'Такси',
      subtitle: 'Сегодня, 09:05',
      amount: '−640 ₽',
      color: AppColors.skyTile,
      asset: 'assets/icons/automobile.png',
      positive: false,
    ),
    _TransactionData(
      title: 'Зарплата',
      subtitle: '28 ноября',
      amount: '+85 000 ₽',
      color: AppColors.mintTile,
      asset: 'assets/icons/money_bag.png',
      positive: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.divider,
                indent: 56,
                endIndent: 12,
              ),
            _TransactionRow(data: _items[i]),
          ],
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.data});

  final _TransactionData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          ClayIcon(
            asset: data.asset,
            size: 36,
            background: data.color.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  data.subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          MoneyText(
            data.amount,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: data.positive ? AppColors.mintInk : AppColors.coralInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionData {
  const _TransactionData({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.color,
    required this.asset,
    required this.positive,
  });

  final String title;
  final String subtitle;
  final String amount;
  final Color color;
  final String asset;
  final bool positive;
}
