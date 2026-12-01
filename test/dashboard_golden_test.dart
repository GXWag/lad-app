import 'package:cozy_glass/app.dart';
import 'package:cozy_glass/core/app_controller.dart';
import 'package:cozy_glass/core/db/app_database.dart';
import 'package:cozy_glass/features/settings/sync_settings_card.dart';
import 'package:cozy_glass/features/shell/main_shell.dart';
import 'package:cozy_glass/widgets/bottom_dock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _iconAssets = <String>[
  'assets/icons/credit_card.png',
  'assets/icons/money_bag.png',
  'assets/icons/check_mark.png',
  'assets/icons/bar_chart.png',
  'assets/icons/house.png',
  'assets/icons/globe.png',
  'assets/icons/gift.png',
  'assets/icons/shopping_cart.png',
  'assets/icons/automobile.png',
  'assets/icons/heart.png',
  'assets/icons/rocket.png',
  'assets/icons/pot_of_food.png',
  'assets/icons/party.png',
  'assets/icons/light_bulb.png',
  'assets/icons/bank.png',
  'assets/icons/money_wings.png',
];

late AppDatabase database;
late AppController controller;

Future<void> _loadFonts() async {
  await initializeDateFormatting('ru_RU');
  final manrope = FontLoader('Manrope');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    manrope.addFont(rootBundle.load('assets/fonts/Manrope-$weight.ttf'));
  }
  await manrope.load();

  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(CozyGlassApp(controller: controller));
  await tester.pumpAndSettle();

  final context = tester.element(find.byType(MainShell));
  await tester.runAsync(() async {
    for (final asset in _iconAssets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
    database = await AppDatabase.open(inMemory: true);
    controller = AppController(database);
    await controller.init();
    await controller.seedDemo();
  });

  tearDownAll(() async {
    await database.close();
  });

  testWidgets('dashboard fits a 390 x 844 phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);

    await expectLater(
      find.byType(MainShell),
      matchesGoldenFile('goldens/dashboard.png'),
    );
  });

  testWidgets('dashboard full layout', (tester) async {
    tester.view.physicalSize = const Size(390, 1180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);

    await expectLater(
      find.byType(MainShell),
      matchesGoldenFile('goldens/dashboard_full.png'),
    );
  });

  testWidgets('money screen', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomDock),
        matching: find.text('Деньги'),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MainShell),
      matchesGoldenFile('goldens/money.png'),
    );
  });

  testWidgets('tasks screen', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomDock),
        matching: find.text('Задачи'),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MainShell),
      matchesGoldenFile('goldens/tasks.png'),
    );
  });

  testWidgets('analytics screen', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomDock),
        matching: find.text('Аналитика'),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MainShell),
      matchesGoldenFile('goldens/analytics.png'),
    );
  });

  testWidgets('transaction sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomDock),
        matching: find.text('Деньги'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-transaction')));
    await tester.pumpAndSettle();

    expect(find.text('Новая операция'), findsOneWidget);
    await expectLater(
      find.byType(CozyGlassApp),
      matchesGoldenFile('goldens/transaction_sheet.png'),
    );
  });

  testWidgets('task sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomDock),
        matching: find.text('Задачи'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-task')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Новая задача'), findsOneWidget);
    await expectLater(
      find.byType(CozyGlassApp),
      matchesGoldenFile('goldens/task_sheet.png'),
    );
  });

  testWidgets('settings screen', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('open-settings')));
    await tester.pumpAndSettle();

    expect(find.text('Настройки'), findsOneWidget);
    await expectLater(
      find.byType(CozyGlassApp),
      matchesGoldenFile('goldens/settings.png'),
    );
  });

  testWidgets('account editor', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Счёт'));
    await tester.pumpAndSettle();

    expect(find.text('Новый счёт'), findsOneWidget);
    await expectLater(
      find.byType(CozyGlassApp),
      matchesGoldenFile('goldens/account_editor.png'),
    );
  });

  testWidgets('category editor', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('open-settings')));
    await tester.pumpAndSettle();
    final configure = find.text('+ Категория');
    await tester.ensureVisible(configure);
    await tester.pumpAndSettle();
    await tester.tap(configure);
    await tester.pumpAndSettle();

    expect(find.text('Новая категория'), findsOneWidget);
    await expectLater(
      find.byType(CozyGlassApp),
      matchesGoldenFile('goldens/category_editor.png'),
    );
  });

  testWidgets('sync setup screen', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('open-settings')));
    await tester.pumpAndSettle();
    final configure = find.descendant(
      of: find.byType(SyncSettingsCard),
      matching: find.text('Настроить'),
    );
    await tester.ensureVisible(configure);
    await tester.pumpAndSettle();
    await tester.tap(configure);
    await tester.pumpAndSettle();

    expect(find.text('Синхронизация'), findsOneWidget);
    await expectLater(
      find.byType(CozyGlassApp),
      matchesGoldenFile('goldens/sync_setup.png'),
    );
  });
}
