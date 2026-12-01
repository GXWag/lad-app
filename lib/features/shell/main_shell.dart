import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/bottom_dock.dart';
import '../analytics/analytics_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../money/money_screen.dart';
import '../tasks/tasks_screen.dart';
import 'desktop_sidebar.dart';
import 'quick_add_sheet.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _select(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  Future<void> _openQuickAdd() async {
    await showQuickAdd(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final screens = [
      DashboardScreen(
        onOpenTasks: () => _select(2),
        onOpenMoney: () => _select(1),
      ),
      const MoneyScreen(),
      const TasksScreen(),
      const AnalyticsScreen(),
    ];
    final body = IndexedStack(index: _index, children: screens);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          if (isDesktop)
            SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DesktopSidebar(
                    selectedIndex: _index,
                    onSelect: _select,
                    onAdd: _openQuickAdd,
                  ),
                  Expanded(child: body),
                ],
              ),
            )
          else
            SafeArea(bottom: false, child: body),
          if (!isDesktop)
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: BottomDock(
                        selectedIndex: _index,
                        onSelect: _select,
                        onAdd: _openQuickAdd,
                      ),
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
