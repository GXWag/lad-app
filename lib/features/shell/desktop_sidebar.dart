import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../core/app_scope.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/surfaces.dart';
import '../settings/settings_screen.dart';

class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    const navItems = [
      (0, Icons.home_rounded, 'Главная'),
      (1, Icons.account_balance_wallet_rounded, 'Деньги'),
      (2, Icons.checklist_rounded, 'Задачи'),
      (3, Icons.insights_rounded, 'Аналитика'),
    ];

    return Container(
      width: 236,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD9F0EA), Color(0xFFC6E7DE)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.mintDeep.withValues(alpha: 0.12),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Text(
                  'Лад',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 15,
                  color: AppColors.violet,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'деньги и задачи',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.inkMuted,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.62),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppGradients.primary,
                  ),
                  child: Text(
                    controller.userName.isEmpty
                        ? 'А'
                        : controller.userName.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const Text(
                        'личный профиль',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (final item in navItems) ...[
            _NavItem(
              icon: item.$2,
              label: item.$3,
              active: selectedIndex == item.$1,
              onTap: () => onSelect(item.$1),
            ),
            const SizedBox(height: 5),
          ],
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppShadows.fab,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 20, color: AppColors.white),
                  SizedBox(width: 6),
                  Text(
                    'Добавить',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          _MiniBudget(controller: controller),
          const SizedBox(height: 10),
          _NavItem(
            icon: Icons.settings_rounded,
            label: 'Настройки',
            active: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 11,
                color: AppColors.inkMuted.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 4),
              Text(
                controller.syncConfigured ? 'облако' : 'локальный режим',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? AppColors.white.withValues(alpha: 0.66)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          border: active
              ? Border.all(
                  color: AppColors.white.withValues(alpha: 0.75),
                  width: 1,
                )
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: active ? AppColors.violet : AppColors.inkSoft,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.ink : AppColors.inkSoft,
              ),
            ),
            if (active) ...[
              const Spacer(),
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: AppColors.violet,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniBudget extends StatelessWidget {
  const _MiniBudget({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final budget = controller.monthlyBudgetMinor;
    final spent = controller.monthExpense;
    final progress = budget <= 0
        ? 0.0
        : (spent / budget).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.68),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.savings_outlined, size: 16, color: AppColors.violet),
              SizedBox(width: 6),
              Text(
                'Бюджет месяца',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          MoneyText(
            budget <= 0 ? 'Не задан' : formatMoney(budget - spent),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(
                  height: 5,
                  color: AppColors.white.withValues(alpha: 0.6),
                ),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    height: 5,
                    decoration: const BoxDecoration(
                      gradient: AppGradients.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
