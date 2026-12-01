import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class UpcomingPayments extends StatelessWidget {
  const UpcomingPayments({super.key});

  static const _items = <_PaymentData>[
    _PaymentData(
      title: 'Аренда',
      amount: '45 000 ₽',
      date: '5 дек',
      color: AppColors.peach,
      asset: 'assets/icons/house.png',
    ),
    _PaymentData(
      title: 'Интернет',
      amount: '900 ₽',
      date: '7 дек',
      color: AppColors.skyTile,
      asset: 'assets/icons/globe.png',
    ),
    _PaymentData(
      title: 'День рождения',
      amount: '3 000 ₽',
      date: '12 дек',
      color: AppColors.lavender,
      asset: 'assets/icons/gift.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        clipBehavior: Clip.none,
        physics: const BouncingScrollPhysics(),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return _PaymentCard(data: _items[index]);
        },
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.data});

  final _PaymentData data;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: ClayCard(
        color: data.color,
        radius: 22,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClayIcon(asset: data.asset, size: 34),
                const Spacer(),
                Text(
                  data.date,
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
              data.amount,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              data.title,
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
    );
  }
}

class _PaymentData {
  const _PaymentData({
    required this.title,
    required this.amount,
    required this.date,
    required this.color,
    required this.asset,
  });

  final String title;
  final String amount;
  final String date;
  final Color color;
  final String asset;
}
