import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/bottom_dock.dart';
import '../../widgets/section_header.dart';
import 'widgets/balance_card.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/focus_card.dart';
import 'widgets/recent_transactions.dart';
import 'widgets/stats_grid.dart';
import 'widgets/upcoming_payments.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const _contentMaxWidth = 430.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 132),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const DashboardHeader(),
                          const SizedBox(height: 20),
                          const BalanceCard(),
                          const SizedBox(height: 16),
                          const StatsGrid(),
                          const SizedBox(height: 26),
                          const SectionHeader(
                            title: 'Фокус дня',
                            action: 'Все задачи',
                          ),
                          const SizedBox(height: 12),
                          const FocusCard(),
                          const SizedBox(height: 26),
                          const SectionHeader(
                            title: 'Ближайшие',
                            action: 'Все',
                          ),
                          const SizedBox(height: 12),
                          const UpcomingPayments(),
                          const SizedBox(height: 26),
                          const SectionHeader(
                            title: 'Последние операции',
                            action: 'Все',
                          ),
                          const SizedBox(height: 12),
                          const RecentTransactions(),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: BottomDock(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
