import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/app_controller.dart';
import 'core/db/app_database.dart';
import 'core/sync/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru_RU');

  try {
    final database = await AppDatabase.open();
    final controller = AppController(database);
    await controller.init();
    runApp(CozyGlassApp(controller: controller));

    // Pull cloud changes in the background on launch if sync is configured.
    final sync = SyncService(db: database, deviceId: controller.deviceId);
    unawaited(
      sync
          .syncSaved()
          .then((_) => controller.reloadAll())
          .catchError((Object _) {}),
    );
  } catch (error) {
    runApp(_StartupErrorApp(error: error));
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF7F1E8),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 42,
                  color: Color(0xFFD95745),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Не удалось запустить приложение',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2B2440),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6F6686),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
