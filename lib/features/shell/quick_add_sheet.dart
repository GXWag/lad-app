import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/money_transaction.dart';
import '../../theme/app_colors.dart';
import '../../widgets/surfaces.dart';
import '../money/add_transaction_sheet.dart';
import '../tasks/add_task_sheet.dart';

enum QuickAddAction { expense, income, task, transfer }

Future<void> showQuickAdd(BuildContext context) async {
  final action = await showModalBottomSheet<QuickAddAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.25),
    builder: (_) => const _QuickAddSheet(),
  );
  if (action == null || !context.mounted) return;
  final controller = AppScope.of(context);
  switch (action) {
    case QuickAddAction.expense:
      await openTransactionSheet(
        context,
        controller: controller,
        kind: TransactionKind.expense,
      );
    case QuickAddAction.income:
      await openTransactionSheet(
        context,
        controller: controller,
        kind: TransactionKind.income,
      );
    case QuickAddAction.task:
      await openTaskSheet(context);
    case QuickAddAction.transfer:
      await openTransactionSheet(
        context,
        controller: controller,
        kind: TransactionKind.transfer,
      );
  }
}

class _QuickAddSheet extends StatelessWidget {
  const _QuickAddSheet();

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        QuickAddAction.expense,
        'Расход',
        'Продукты, такси, аренда',
        AppColors.peach,
        AppColors.coralInk,
        'assets/icons/credit_card.png',
      ),
      (
        QuickAddAction.income,
        'Доход',
        'Зарплата, подарок',
        AppColors.mintTile,
        AppColors.mintInk,
        'assets/icons/money_bag.png',
      ),
      (
        QuickAddAction.task,
        'Задача',
        'Срок, проект, напоминание',
        AppColors.butterTile,
        Color(0xFFAE7418),
        'assets/icons/check_mark.png',
      ),
      (
        QuickAddAction.transfer,
        'Перевод',
        'Между счетами',
        AppColors.lavender,
        AppColors.violet,
        'assets/icons/bank.png',
      ),
    ];

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFCF7), Color(0xFFFFF2E8)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.8),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.18),
                blurRadius: 30,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.inkMuted.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text(
                      'Что добавить?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.55,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop(item.$1);
                      },
                      child: ClayCard(
                        color: item.$4,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClayIcon(
                              asset: item.$6,
                              size: 40,
                              background: AppColors.white.withValues(
                                alpha: 0.55,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.$2,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: item.$5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.$3,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      height: 1.2,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
