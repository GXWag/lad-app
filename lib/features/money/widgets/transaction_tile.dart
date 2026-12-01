import 'package:material_ui/material_ui.dart';

import '../../../core/app_scope.dart';
import '../../../core/models/money_transaction.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.transaction,
    required this.onTap,
    super.key,
    this.showDate = false,
    this.showChevron = false,
  });

  final MoneyTransaction transaction;
  final VoidCallback onTap;
  final bool showDate;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final category = controller.categoryById(transaction.categoryId);
    final account = controller.accountById(transaction.accountId);
    final icon = transaction.isTransfer
        ? 'assets/icons/credit_card.png'
        : (category?.icon ?? 'assets/icons/money_wings.png');
    final color = transaction.isTransfer
        ? AppColors.lavender
        : Color(category?.color ?? 0xFFFFE4DA);
    final title = transaction.isTransfer
        ? 'Перевод'
        : (category?.name ?? 'Операция');
    final subtitleParts = [
      if (showDate) dayHeader(transaction.date),
      if (account != null) account.name,
      if (transaction.note.isNotEmpty) transaction.note,
    ];
    final subtitle = subtitleParts.join(' · ');

    final amount = switch (transaction.kind) {
      TransactionKind.expense => formatMoney(
        -transaction.amountMinor,
        signed: true,
      ),
      TransactionKind.income => formatMoney(
        transaction.amountMinor,
        signed: true,
      ),
      TransactionKind.transfer => formatMoney(transaction.amountMinor),
    };
    final amountColor = switch (transaction.kind) {
      TransactionKind.expense => AppColors.coralInk,
      TransactionKind.income => AppColors.mintInk,
      TransactionKind.transfer => AppColors.inkSoft,
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ClayIcon(
              asset: icon,
              size: 38,
              background: color.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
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
            const SizedBox(width: 6),
            MoneyText(
              amount,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: amountColor,
              ),
            ),
            if (showChevron) ...[
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: AppColors.inkMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
