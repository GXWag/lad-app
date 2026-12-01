import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/money_transaction.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/surfaces.dart';
import '../settings/settings_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final income = controller.monthIncomeMinor(_month);
    final expense = controller.monthExpenseMinor(_month);
    final net = income - expense;
    final slices = _buildSlices(controller.expenseByCategory(_month));
    final recentDaily = _buildRecentDaily(controller.transactions);
    final budget = controller.monthlyBudgetMinor;
    final budgetProgress = budget <= 0
        ? 0.0
        : (expense / budget).clamp(0.0, 1.0).toDouble();

    final summary = _SummaryCard(
      month: _month,
      income: income,
      expense: expense,
      net: net,
    );
    final donut = _DonutCard(slices: slices, total: expense);
    final bars = _DailyBarsCard(daily: recentDaily, days: 14);
    final budgetCard = _BudgetCard(
      budget: budget,
      spent: expense,
      progress: budgetProgress,
      onEdit: () => _editBudget(context),
    );
    final topCategories = _TopCategoriesCard(slices: slices);
    final monthSwitcher = _MonthSwitcher(
      month: _month,
      onPrevious: () =>
          setState(() => _month = DateTime(_month.year, _month.month - 1)),
      onNext: () =>
          setState(() => _month = DateTime(_month.year, _month.month + 1)),
      onToday: () {
        final now = DateTime.now();
        setState(() => _month = DateTime(now.year, now.month));
      },
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, isDesktop),
        const SizedBox(height: 16),
        monthSwitcher,
        const SizedBox(height: 18),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    summary,
                    const SizedBox(height: 16),
                    budgetCard,
                    const SizedBox(height: 16),
                    topCategories,
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [donut, const SizedBox(height: 16), bars],
                ),
              ),
            ],
          )
        else ...[
          summary,
          const SizedBox(height: 16),
          donut,
          const SizedBox(height: 16),
          bars,
          const SizedBox(height: 16),
          budgetCard,
          const SizedBox(height: 16),
          topCategories,
        ],
      ],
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

  Widget _buildHeader(BuildContext context, bool isDesktop) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Аналитика',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Куда уходят деньги и как идёт месяц',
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
      ],
    );
  }

  Map<int, int> _buildRecentDaily(List<MoneyTransaction> transactions) {
    final now = dateOnly(DateTime.now());
    final result = <int, int>{};
    for (final transaction in transactions) {
      if (!transaction.isExpense) continue;
      final date = parseDateKey(transaction.date);
      if (date == null) continue;
      final difference = now.difference(date).inDays;
      if (difference < 0 || difference >= 14) continue;
      final index = 14 - difference;
      result[index] = (result[index] ?? 0) + transaction.amountMinor;
    }
    return result;
  }

  List<_CategorySlice> _buildSlices(Map<String, int> source) {
    final controller = AppScope.of(context);
    final entries = source.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    const palette = [
      Color(0xFF7C5CFC),
      Color(0xFF2FBF9B),
      Color(0xFFFF8E7A),
      Color(0xFFFFC46B),
      Color(0xFF8FC7FF),
      Color(0xFFB39DFF),
    ];
    final slices = <_CategorySlice>[];
    var other = 0;
    for (var i = 0; i < entries.length; i++) {
      if (i < 5) {
        final category = controller.categoryById(entries[i].key);
        slices.add(
          _CategorySlice(
            name: category?.name ?? 'Другое',
            amount: entries[i].value,
            color: palette[i % palette.length],
            icon: category?.icon ?? 'assets/icons/money_wings.png',
          ),
        );
      } else {
        other += entries[i].value;
      }
    }
    if (other > 0) {
      slices.add(
        _CategorySlice(
          name: 'Остальное',
          amount: other,
          color: palette[5],
          icon: 'assets/icons/money_wings.png',
        ),
      );
    }
    return slices;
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
    await controller.setMonthlyBudget(parseMoneyInput(result) ?? 0);
  }
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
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
          _Arrow(icon: Icons.chevron_left_rounded, onTap: onPrevious),
          Expanded(
            child: Center(
              child: Text(
                monthTitle(month),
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
              onPressed: onToday,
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
          _Arrow(icon: Icons.chevron_right_rounded, onTap: onNext),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.onTap});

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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.month,
    required this.income,
    required this.expense,
    required this.net,
  });

  final DateTime month;
  final int income;
  final int expense;
  final int net;

  @override
  Widget build(BuildContext context) {
    final positive = net >= 0;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Итог за месяц',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
              const Spacer(),
              Text(
                monthTitle(month),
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
            formatMoney(net, signed: true),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
              color: positive ? AppColors.mintInk : AppColors.coralInk,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryPill(
                  label: 'Доход',
                  amount: formatMoney(income, signed: true),
                  color: AppColors.mintTile,
                  accent: AppColors.mintInk,
                  icon: Icons.add_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryPill(
                  label: 'Расход',
                  amount: formatMoney(-expense, signed: true),
                  color: AppColors.peach,
                  accent: AppColors.coralInk,
                  icon: Icons.remove_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.amount,
    required this.color,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String amount;
  final Color color;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.58),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 13, color: accent),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                MoneyText(
                  amount,
                  style: TextStyle(
                    fontSize: 11,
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

class _DonutCard extends StatelessWidget {
  const _DonutCard({required this.slices, required this.total});

  final List<_CategorySlice> slices;
  final int total;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Куда уходят деньги',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          if (total <= 0)
            const _ChartEmpty(
              text: 'Добавь расходы, и здесь появится структура трат.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 430;
                final chart = _DonutChart(slices: slices, total: total);
                final legend = _Legend(slices: slices, total: total);
                if (compact) {
                  return Column(
                    children: [
                      Center(child: chart),
                      const SizedBox(height: 14),
                      legend,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    chart,
                    const SizedBox(width: 22),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({required this.slices, required this.total});

  final List<_CategorySlice> slices;
  final int total;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 164,
      height: 164,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(164),
            painter: _DonutPainter(slices: slices),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Расход',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 1),
              MoneyText(
                formatMoney(total),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices});

  final List<_CategorySlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(
      center: center,
      radius: size.shortestSide / 2 - 12,
    );
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.amount);
    final track = Paint()
      ..color = AppColors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20;
    canvas.drawCircle(center, rect.width / 2, track);
    if (total <= 0) return;

    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep = 2 * math.pi * (slice.amount / total);
      if (sweep <= 0) continue;
      final gap = math.min(0.035, sweep * 0.12);
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start + gap / 2, sweep - gap, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.slices != slices;
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.slices, required this.total});

  final List<_CategorySlice> slices;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final slice in slices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: slice.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Image.asset(slice.icon, fit: BoxFit.contain),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    slice.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
                MoneyText(
                  formatMoney(slice.amount),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${(slice.amount / total * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DailyBarsCard extends StatelessWidget {
  const _DailyBarsCard({required this.daily, required this.days});

  final Map<int, int> daily;
  final int days;

  @override
  Widget build(BuildContext context) {
    final total = daily.values.fold<int>(0, (sum, value) => sum + value);
    final maxValue = daily.values.fold<int>(0, math.max);
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Расходы за 14 дней',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              if (total > 0)
                Text(
                  'макс. ${formatMoney(maxValue)}',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (total <= 0)
            const _ChartEmpty(text: 'Пока нет расходов за этот месяц.')
          else ...[
            SizedBox(
              height: 132,
              width: double.infinity,
              child: CustomPaint(
                painter: _DailyBarsPainter(daily: daily, days: days),
              ),
            ),
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('14 дней назад', style: _axisStyle),
                Text('7 дней', style: _axisStyle),
                Text('сегодня', style: _axisStyle),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static const _axisStyle = TextStyle(
    fontSize: 9,
    fontWeight: FontWeight.w600,
    color: AppColors.inkMuted,
  );
}

class _DailyBarsPainter extends CustomPainter {
  _DailyBarsPainter({required this.daily, required this.days});

  final Map<int, int> daily;
  final int days;

  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = daily.values.fold<int>(0, math.max);
    if (maxValue <= 0) return;
    const gap = 3.0;
    final barWidth = (size.width - gap * (days - 1)) / days;
    final baseline = size.height;
    for (var day = 1; day <= days; day++) {
      final value = daily[day] ?? 0;
      final height = value <= 0
          ? 2.0
          : math.max(5.0, math.sqrt(value / maxValue) * (size.height - 4));
      final x = (day - 1) * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, baseline - height, barWidth, height),
        const Radius.circular(3),
      );
      final paint = Paint()
        ..color = value == maxValue
            ? AppColors.mintDeep
            : AppColors.violet.withValues(alpha: value <= 0 ? 0.15 : 0.5);
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DailyBarsPainter oldDelegate) {
    return oldDelegate.daily != daily || oldDelegate.days != days;
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.spent,
    required this.progress,
    required this.onEdit,
  });

  final int budget;
  final int spent;
  final double progress;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      color: AppColors.lavender,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ClayIcon(asset: 'assets/icons/bar_chart.png', size: 36),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Бюджет месяца',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text(
                  'Настроить',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                budget <= 0 ? '—' : '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  budget <= 0
                      ? 'Бюджет не задан'
                      : '${formatMoney(spent)} из ${formatMoney(budget)}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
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
          const SizedBox(height: 8),
          Text(
            budget <= 0
                ? 'Поставь лимит — покажем, сколько осталось.'
                : progress >= 1
                ? 'Бюджет исчерпан. Можно скорректировать лимит.'
                : 'Осталось ${formatMoney(budget - spent)}',
            style: TextStyle(
              fontSize: 10,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: progress >= 1 ? AppColors.coralInk : AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopCategoriesCard extends StatelessWidget {
  const _TopCategoriesCard({required this.slices});

  final List<_CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.amount);
    return ClayCard(
      color: const Color(0xFFFFFBF5),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Топ категорий',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          if (slices.isEmpty)
            const Text(
              'Пока нет данных.',
              style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
            )
          else
            for (final slice in slices.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Image.asset(slice.icon, fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        slice.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                    MoneyText(
                      formatMoney(slice.amount),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 42,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Stack(
                          children: [
                            Container(
                              height: 5,
                              color: AppColors.white.withValues(alpha: 0.6),
                            ),
                            FractionallySizedBox(
                              widthFactor: total <= 0
                                  ? 0
                                  : slice.amount / total,
                              child: Container(height: 5, color: slice.color),
                            ),
                          ],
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

class _ChartEmpty extends StatelessWidget {
  const _ChartEmpty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.insights_rounded,
            size: 30,
            color: AppColors.inkMuted,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: AppColors.inkMuted,
            ),
          ),
        ],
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

class _CategorySlice {
  const _CategorySlice({
    required this.name,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String name;
  final int amount;
  final Color color;
  final String icon;
}
