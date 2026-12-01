import 'package:material_ui/material_ui.dart';

import 'features/dashboard/dashboard_screen.dart';
import 'theme/app_theme.dart';

class CozyGlassApp extends StatelessWidget {
  const CozyGlassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Лад',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const DashboardScreen(),
    );
  }
}
