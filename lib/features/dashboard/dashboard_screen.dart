import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/money_transaction.dart';
import '../../core/utils/dates.dart';
import '../../widgets/section_header.dart';
import '../money/add_transaction_sheet.dart';
import '../settings/settings_screen.dart';
import '../tasks/add_task_sheet.dart';
import 'widgets/balance_card.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/focus_card.dart';
import 'widgets/recent_transactions.dart';
import 'widgets/stats_grid.dart';
import 'widgets/upcoming_payments.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.onOpenTasks,
    required this.onOpenMoney,
    super.key,
  });

  final VoidCallback onOpenTasks;
  final VoidCallback onOpenMoney;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final now = DateTime.now();
    final previousMonth = DateTime(now.year, now.month - 1, 1);
    final spent = controller.monthExpenseMinor(now);
    final income = controller.monthIncomeMinor(now);
    final previousSpent = controller.monthExpenseMinor(previousMonth);
    final previousIncome = controller.monthIncomeMinor(previousMonth);
    final previousCount = controller.transactionsForMonth(previousMonth).length;
    final spentDeltaRaw = previousCount >= 3 && previousSpent > 0
        ? ((spent - previousSpent) / previousSpent * 100).round()
        : null;
    final incomeDeltaRaw = previousCount >= 3 && previousIncome > 0
        ? ((income - previousIncome) / previousIncome * 100).round()
        : null;
    final spentDelta = spentDeltaRaw != null && spentDeltaRaw.abs() <= 100
        ? spentDeltaRaw
        : null;
    final incomeDelta = incomeDeltaRaw != null && incomeDeltaRaw.abs() <= 100
        ? incomeDeltaRaw
        : null;
    final tasks = controller.focusTasks;
    final stats = controller.todayTaskStats;
    final upcoming = controller.upcomingPayments.take(6).toList();
    final recent = controller.recentTransactions;
    final reminders = tasks.where((task) => !task.done).length;
    final expenseByDay = <String, int>{};
    for (final transaction in controller.transactions) {
      if (transaction.kind != TransactionKind.expense) continue;
      expenseByDay[transaction.date] =
          (expenseByDay[transaction.date] ?? 0) + transaction.amountMinor;
    }
    final sparkline = _buildSparkline(expenseByDay);

    final header = DashboardHeader(
      userName: controller.userName,
      remindersCount: reminders,
      onOpenSettings: () => _openSettings(context),
      onOpenReminders: onOpenTasks,
    );

    final balance = BalanceCard(
      balanceMinor: controller.totalBalanceMinor,
      incomeMinor: income,
      expenseMinor: spent,
      sparkline: sparkline,
      syncLabel: controller.syncConfigured ? 'Облако' : 'Локально',
      syncOk: controller.syncConfigured,
      onTap: onOpenMoney,
    );

    final statsGrid = StatsGrid(
      spentMinor: spent,
      incomeMinor: income,
      tasksDone: stats.done,
      tasksTotal: stats.total,
      budgetPercent: controller.budgetProgress,
      budgetRemainingMinor: controller.budgetRemainingMinor,
      spentDeltaPercent: spentDelta,
      incomeDeltaPercent: incomeDelta,
    );

    final focus = FocusCard(
      tasks: tasks,
      doneToday: stats.done,
      totalToday: stats.total,
      projectLabel: (task) =>
          controller.projectById(task.projectId)?.name ?? '',
      onToggle: (task) => controller.toggleTask(task),
      onOpenTask: (task) => openTaskSheet(context, task: task),
      onAddTask: () => openTaskSheet(context),
      onOpenAll: onOpenTasks,
    );

    final upcomingWidget = upcoming.isEmpty
        ? null
        : UpcomingPayments(
            tasks: upcoming,
            onOpen: (task) => openTaskSheet(context, task: task),
          );

    final recentWidget = RecentTransactions(
      transactions: recent,
      onAdd: () => openTransactionSheet(
        context,
        controller: controller,
        kind: TransactionKind.expense,
      ),
      onOpen: (transaction) => openTransactionSheet(
        context,
        controller: controller,
        transaction: transaction,
      ),
    );

    final content = isDesktop
        ? _desktopContent(
            header: header,
            balance: balance,
            stats: statsGrid,
            focus: focus,
            upcoming: upcomingWidget,
            recent: recentWidget,
            onOpenTasks: onOpenTasks,
            onOpenMoney: onOpenMoney,
          )
        : _mobileContent(
            header: header,
            balance: balance,
            stats: statsGrid,
            focus: focus,
            upcoming: upcomingWidget,
            recent: recentWidget,
            onOpenTasks: onOpenTasks,
            onOpenMoney: onOpenMoney,
          );

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 20,
        isDesktop ? 28 : 10,
        isDesktop ? 28 : 20,
        isDesktop ? 36 : 140,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: content,
        ),
      ),
    );
  }

  Widget _mobileContent({
    required Widget header,
    required Widget balance,
    required Widget stats,
    required Widget focus,
    required Widget? upcoming,
    required Widget recent,
    required VoidCallback onOpenTasks,
    required VoidCallback onOpenMoney,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 20),
        balance,
        const SizedBox(height: 16),
        stats,
        const SizedBox(height: 26),
        SectionHeader(
          title: 'Фокус дня',
          action: 'Все задачи',
          onAction: onOpenTasks,
        ),
        const SizedBox(height: 12),
        focus,
        if (upcoming != null) ...[
          const SizedBox(height: 26),
          SectionHeader(
            title: 'Ближайшие',
            action: 'Все',
            onAction: onOpenTasks,
          ),
          const SizedBox(height: 12),
          upcoming,
        ],
        const SizedBox(height: 26),
        SectionHeader(
          title: 'Последние операции',
          action: 'Все',
          onAction: onOpenMoney,
        ),
        const SizedBox(height: 12),
        recent,
      ],
    );
  }

  Widget _desktopContent({
    required Widget header,
    required Widget balance,
    required Widget stats,
    required Widget focus,
    required Widget? upcoming,
    required Widget recent,
    required VoidCallback onOpenTasks,
    required VoidCallback onOpenMoney,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  balance,
                  const SizedBox(height: 16),
                  stats,
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: 'Последние операции',
                    action: 'Все',
                    onAction: onOpenMoney,
                  ),
                  const SizedBox(height: 12),
                  recent,
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: 'Фокус дня',
                    action: 'Все задачи',
                    onAction: onOpenTasks,
                  ),
                  const SizedBox(height: 12),
                  focus,
                  if (upcoming != null) ...[
                    const SizedBox(height: 26),
                    SectionHeader(
                      title: 'Ближайшие',
                      action: 'Все',
                      onAction: onOpenTasks,
                    ),
                    const SizedBox(height: 12),
                    upcoming,
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<double> _buildSparkline(Map<String, int> daily) {
    final now = dateOnly(DateTime.now());
    final values = <int>[];
    for (var i = 13; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      values.add(daily[dateKey(day)] ?? 0);
    }
    final maxValue = values.fold<int>(0, math.max);
    if (maxValue <= 0) return const [];
    return values
        .map((value) => 0.15 + 0.75 * math.sqrt(value / maxValue))
        .toList(growable: false);
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }
}
