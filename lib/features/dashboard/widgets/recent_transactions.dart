import 'package:material_ui/material_ui.dart';

import '../../../core/app_scope.dart';
import '../../../core/models/money_transaction.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/surfaces.dart';

class RecentTransactions extends StatelessWidget {
  const RecentTransactions({
    required this.transactions,
    required this.onOpen,
    required this.onAdd,
    super.key,
  });

  final List<MoneyTransaction> transactions;
  final ValueChanged<MoneyTransaction> onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.72),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            const ClayIcon(asset: 'assets/icons/credit_card.png', size: 40),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Пока нет операций',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Добавь первый расход или доход.',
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
              onPressed: onAdd,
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
          for (var i = 0; i < transactions.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.divider,
                indent: 56,
                endIndent: 12,
              ),
            _TransactionRow(
              transaction: transactions[i],
              onTap: () => onOpen(transactions[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction, required this.onTap});

  final MoneyTransaction transaction;
  final VoidCallback onTap;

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
    final subtitle = [
      dayHeader(transaction.date),
      if (account != null) account.name,
    ].join(' · ');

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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            ClayIcon(
              asset: icon,
              size: 36,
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
              ),
            ),
            MoneyText(
              amount,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
