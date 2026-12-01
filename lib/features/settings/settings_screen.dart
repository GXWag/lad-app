import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/account.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/surfaces.dart';
import 'editors.dart';
import 'sync_settings_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 20, 8),
                  child: Row(
                    children: [
                      _RoundButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Настройки',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProfileCard(
                              name: controller.userName,
                              onEdit: () => _editName(context),
                            ),
                            const SizedBox(height: 16),
                            _BudgetCard(
                              budgetMinor: controller.monthlyBudgetMinor,
                              spentMinor: controller.monthExpense,
                              onEdit: () => _editBudget(context),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                const _SectionTitle('Счета'),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => openAccountEditor(context),
                                  child: const Text(
                                    '+ Счёт',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.violet,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            for (final account
                                in controller.activeAccounts) ...[
                              _AccountRow(
                                account: account,
                                onTap: () => openAccountEditor(
                                  context,
                                  account: account,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const _SectionTitle('Категории'),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => openCategoryEditor(context),
                                  child: const Text(
                                    '+ Категория',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.violet,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _CategoriesPreview(),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const _SectionTitle('Проекты'),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => openProjectEditor(context),
                                  child: const Text(
                                    '+ Проект',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.violet,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _ProjectsPreview(),
                            const SizedBox(height: 24),
                            const _SectionTitle('Данные'),
                            const SizedBox(height: 10),
                            _DataCard(
                              demoSeeded: controller.isDemoSeeded,
                              onSeedDemo: () => _seedDemo(context),
                              onClear: () => _clearData(context),
                            ),
                            const SizedBox(height: 24),
                            const _SectionTitle('Синхронизация'),
                            const SizedBox(height: 10),
                            const SyncSettingsCard(),
                            const SizedBox(height: 24),
                            const _AboutCard(),
                          ],
                        ),
                      ),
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

  Future<void> _editName(BuildContext context) async {
    final controller = AppScope.of(context);
    final textController = TextEditingController(text: controller.userName);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Как тебя зовут?'),
        content: TextField(
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Имя'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(textController.text),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (result == null) return;
    await controller.setUserName(result);
  }

  Future<void> _editBudget(BuildContext context) async {
    final controller = AppScope.of(context);
    final textController = TextEditingController(
      text: controller.monthlyBudgetMinor == 0
          ? ''
          : formatAmountForInput(controller.monthlyBudgetMinor),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Бюджет на месяц'),
        content: TextField(
          controller: textController,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'Например, 80 000',
            prefixText: '₽  ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(textController.text),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (result == null) return;
    final parsed = parseMoneyInput(result) ?? 0;
    await controller.setMonthlyBudget(parsed);
  }

  Future<void> _seedDemo(BuildContext context) async {
    final controller = AppScope.of(context);
    await controller.seedDemo();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Примеры добавлены'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _clearData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Очистить операции и задачи?'),
        content: const Text(
          'Счета, категории и проекты останутся. Операции и задачи будут удалены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final controller = AppScope.of(context);
    await controller.clearAllData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Данные очищены'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.name, required this.onEdit});

  final String name;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.primary,
            ),
            child: Text(
              name.isEmpty ? 'А' : name.characters.first.toUpperCase(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Личный профиль',
                  style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: const Text(
              'Изменить',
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
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budgetMinor,
    required this.spentMinor,
    required this.onEdit,
  });

  final int budgetMinor;
  final int spentMinor;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final progress = budgetMinor <= 0
        ? 0.0
        : (spentMinor / budgetMinor).clamp(0.0, 1.0).toDouble();
    return ClayCard(
      color: AppColors.lavender,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ClayIcon(asset: 'assets/icons/bar_chart.png', size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Бюджет на месяц',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      budgetMinor <= 0
                          ? 'Ещё не задан'
                          : '${(progress * 100).round()}% использовано',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              MoneyText(
                budgetMinor <= 0 ? '—' : formatMoney(budgetMinor),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(
                  height: 7,
                  color: AppColors.white.withValues(alpha: 0.55),
                ),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    height: 7,
                    decoration: const BoxDecoration(
                      gradient: AppGradients.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                budgetMinor <= 0
                    ? 'Задай лимит, чтобы видеть свободные деньги'
                    : 'Осталось ${formatMoney((budgetMinor - spentMinor).clamp(0, budgetMinor).toInt())}',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onEdit,
                child: const Text(
                  'Изменить',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account, required this.onTap});

  final Account account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return GestureDetector(
      onTap: onTap,
      child: ClayCard(
        color: Color(account.color),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ClayIcon(asset: account.icon, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                account.name,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            MoneyText(
              formatMoney(controller.accountBalanceMinor(account.id)),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: AppColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoriesPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final category in controller.categories.where(
            (item) => !item.archived,
          ))
            GestureDetector(
              onTap: () => openCategoryEditor(context, category: category),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Color(category.color).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: Image.asset(category.icon, fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      category.name,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          GestureDetector(
            onTap: () => openCategoryEditor(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.violet.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 14, color: AppColors.violet),
                  SizedBox(width: 2),
                  Text(
                    'Добавить',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.violet,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectsPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final project in controller.activeProjects)
            GestureDetector(
              onTap: () => openProjectEditor(context, project: project),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Color(project.color).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Color(project.color).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: Image.asset(project.icon, fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      project.name,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          GestureDetector(
            onTap: () => openProjectEditor(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.violet.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 14, color: AppColors.violet),
                  SizedBox(width: 2),
                  Text(
                    'Добавить',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.violet,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({
    required this.demoSeeded,
    required this.onSeedDemo,
    required this.onClear,
  });

  final bool demoSeeded;
  final VoidCallback onSeedDemo;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Примеры помогут посмотреть, как всё выглядит с данными.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              TextButton(
                onPressed: onSeedDemo,
                child: Text(
                  demoSeeded ? 'Обновить' : 'Заполнить',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppColors.divider),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Удалить все операции и задачи',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coralInk,
                  ),
                ),
              ),
              TextButton(
                onPressed: onClear,
                child: const Text(
                  'Очистить',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coralInk,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return const ClayCard(
      color: Color(0xFFFFFBF5),
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Лад · 0.2.1',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Нативное приложение на Flutter. Android + Windows.',
            style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.58),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.75),
            width: 1,
          ),
        ),
        child: Icon(icon, size: 20, color: AppColors.inkSoft),
      ),
    );
  }
}
