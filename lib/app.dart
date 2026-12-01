import 'package:material_ui/material_ui.dart';

import 'core/app_controller.dart';
import 'core/app_scope.dart';
import 'features/shell/main_shell.dart';
import 'theme/app_theme.dart';

class CozyGlassApp extends StatelessWidget {
  const CozyGlassApp({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: MaterialApp(
        title: 'Лад',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('ru', 'RU'),
        supportedLocales: const [Locale('ru', 'RU'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const MainShell(),
      ),
    );
  }
}
