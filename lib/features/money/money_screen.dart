import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/money_transaction.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/surfaces.dart';
import '../settings/settings_screen.dart';
import 'add_transaction_sheet.dart';
import 'widgets/transaction_tile.dart';

class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});

  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  late DateTime _month;
  TransactionKind? _filter;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _searchController.addListener(() {
      final next = _searchController.text.trim();
      if (next == _query) return;
      setState(() => _query = next);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final monthIncome = controller.monthIncomeMinor(_month);
    final monthExpense = controller.monthExpenseMinor(_month);
    final monthly = controller.transactionsForMonth(_month);
    final filtered = _filterTransactions(monthly, controller);

    final header = _buildHeader(context, isDesktop);
    final monthSelector = _buildMonthSelector(context, isDesktop);
    final hero = _buildHero(context, controller);
    final summary = _buildSummary(monthIncome, monthExpense);
    final search = _buildSearch();
    final filters = _buildFilters();
    final list = _buildList(context, filtered, controller);

    if (isDesktop) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: monthSelector),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 360,
                      child: _DesktopSearchSlot(child: search),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [hero, const SizedBox(height: 16), summary],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [filters, const SizedBox(height: 12), list],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 16),
          monthSelector,
          const SizedBox(height: 16),
          hero,
          const SizedBox(height: 14),
          summary,
          const SizedBox(height: 20),
          search,
          const SizedBox(height: 12),
          filters,
          const SizedBox(height: 16),
          list,
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDesktop) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Деньги',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Счета, доходы и расходы',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        _HeaderIconButton(
          icon: Icons.settings_rounded,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          ),
        ),
        const SizedBox(width: 8),
        if (isDesktop)
          _AddTransactionButton(expanded: true, onTap: () => _openAdd(context))
        else
          _AddTransactionButton(
            expanded: false,
            onTap: () => _openAdd(context),
          ),
      ],
    );
  }

  Widget _buildMonthSelector(BuildContext context, bool isDesktop) {
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.75),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _MonthArrow(
            icon: Icons.chevron_left_rounded,
            onTap: () => setState(
              () => _month = DateTime(_month.year, _month.month - 1),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                monthTitle(_month),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          if (!isCurrent)
            TextButton(
              onPressed: () =>
                  setState(() => _month = DateTime(now.year, now.month)),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text(
                'Сегодня',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.violet,
                ),
              ),
            ),
          _MonthArrow(
            icon: Icons.chevron_right_rounded,
            onTap: () => setState(
              () => _month = DateTime(_month.year, _month.month + 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context, dynamic controller) {
    final accounts = controller.activeAccounts;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Всего на счетах',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
              const Spacer(),
              Text(
                '${accounts.length} счёта',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          MoneyText(
            formatMoney(controller.totalBalanceMinor),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              clipBehavior: Clip.none,
              itemCount: accounts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final account = accounts[index];
                return Container(
                  width: 136,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.7),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 25,
                        height: 25,
                        child: Image.asset(account.icon, fit: BoxFit.contain),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              account.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkMuted,
                              ),
                            ),
                            MoneyText(
                              formatMoney(
                                controller.accountBalanceMinor(account.id),
                              ),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(int income, int expense) {
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'Доход',
            amount: formatMoney(income, signed: true),
            color: AppColors.mintTile,
            accent: AppColors.mintInk,
            asset: 'assets/icons/money_bag.png',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryTile(
            label: 'Расход',
            amount: formatMoney(-expense, signed: true),
            color: AppColors.peach,
            accent: AppColors.coralInk,
            asset: 'assets/icons/credit_card.png',
          ),
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.75),
          width: 1,
        ),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.ink,
        ),
        decoration: InputDecoration(
          icon: const Icon(
            Icons.search_rounded,
            size: 19,
            color: AppColors.inkMuted,
          ),
          hintText: 'Поиск по операциям',
          hintStyle: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
          border: InputBorder.none,
          suffixIcon: _query.isEmpty
              ? null
              : GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    FocusScope.of(context).unfocus();
                  },
                  child: const Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: AppColors.inkMuted,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: 'Все',
            selected: _filter == null,
            onTap: () => setState(() => _filter = null),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Расходы',
            selected: _filter == TransactionKind.expense,
            onTap: () => setState(() => _filter = TransactionKind.expense),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Доходы',
            selected: _filter == TransactionKind.income,
            onTap: () => setState(() => _filter = TransactionKind.income),
          ),
        ],
      ),
    );
  }

  List<MoneyTransaction> _filterTransactions(
    List<MoneyTransaction> source,
    dynamic controller,
  ) {
    final query = _query.toLowerCase();
    return source.where((transaction) {
      if (_filter != null && transaction.kind != _filter) return false;
      if (query.isEmpty) return true;
      final category = controller.categoryById(transaction.categoryId);
      final account = controller.accountById(transaction.accountId);
      final haystack = [
        category?.name ?? '',
        account?.name ?? '',
        transaction.note,
        transaction.date,
        formatMoney(transaction.amountMinor),
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  Widget _buildList(
    BuildContext context,
    List<MoneyTransaction> transactions,
    dynamic controller,
  ) {
    if (transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            const ClayIcon(asset: 'assets/icons/credit_card.png', size: 48),
            const SizedBox(height: 10),
            const Text(
              'Нет операций',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _query.isEmpty && _filter == null
                  ? 'Добавь первый расход или доход за этот месяц.'
                  : 'Попробуй изменить фильтр или запрос.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => _openAdd(context),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Добавить операцию'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.violet,
                textStyle: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final groups = <String, List<MoneyTransaction>>{};
    for (final transaction in transactions) {
      groups.putIfAbsent(transaction.date, () => []).add(transaction);
    }
    final dates = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final date in dates) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
            child: Row(
              children: [
                Text(
                  dayHeader(date),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const Spacer(),
                MoneyText(
                  _dayExpenseLabel(groups[date]!),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.72),
                width: 1,
              ),
            ),
            child: Column(
              children: [
                for (var i = 0; i < groups[date]!.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.divider,
                      indent: 56,
                      endIndent: 12,
                    ),
                  TransactionTile(
                    transaction: groups[date]![i],
                    showChevron: true,
                    onTap: () => openTransactionSheet(
                      context,
                      controller: controller,
                      transaction: groups[date]![i],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  String _dayExpenseLabel(List<MoneyTransaction> transactions) {
    final expense = transactions
        .where((transaction) => transaction.kind == TransactionKind.expense)
        .fold<int>(0, (sum, transaction) => sum + transaction.amountMinor);
    if (expense == 0) return '';
    return '−${formatMoney(expense)}';
  }

  Future<void> _openAdd(BuildContext context) async {
    final controller = AppScope.of(context);
    await openTransactionSheet(
      context,
      controller: controller,
      kind: TransactionKind.expense,
      initialDate: _month == DateTime(DateTime.now().year, DateTime.now().month)
          ? DateTime.now()
          : _month,
    );
  }
}

class _DesktopSearchSlot extends StatelessWidget {
  const _DesktopSearchSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(alignment: Alignment.centerRight, child: child);
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 34,
        height: 34,
        child: Icon(icon, size: 20, color: AppColors.inkSoft),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.75),
            width: 1,
          ),
        ),
        child: Icon(icon, size: 19, color: AppColors.inkSoft),
      ),
    );
  }
}

class _AddTransactionButton extends StatelessWidget {
  const _AddTransactionButton({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('add-transaction'),
      onTap: onTap,
      child: Container(
        height: 42,
        padding: EdgeInsets.symmetric(horizontal: expanded ? 14 : 0),
        width: expanded ? null : 42,
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(15),
          boxShadow: AppShadows.fab,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, size: 20, color: AppColors.white),
            if (expanded) ...[
              const SizedBox(width: 6),
              const Text(
                'Добавить',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.amount,
    required this.color,
    required this.accent,
    required this.asset,
  });

  final String label;
  final String amount;
  final Color color;
  final Color accent;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: color,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClayIcon(asset: asset, size: 34),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                MoneyText(
                  amount,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: accent,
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.violet
              : AppColors.white.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.violet
                : AppColors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.white : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}
