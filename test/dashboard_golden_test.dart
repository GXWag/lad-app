import 'package:cozy_glass/app.dart';
import 'package:cozy_glass/features/dashboard/dashboard_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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
];

Future<void> _loadFonts() async {
  final manrope = FontLoader('Manrope');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    manrope.addFont(rootBundle.load('assets/fonts/Manrope-$weight.ttf'));
  }
  await manrope.load();

  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _pumpDashboard(WidgetTester tester) async {
  await tester.pumpWidget(const CozyGlassApp());
  await tester.pumpAndSettle();

  final context = tester.element(find.byType(DashboardScreen));
  await tester.runAsync(() async {
    for (final asset in _iconAssets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('dashboard fits a 390 x 844 phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpDashboard(tester);

    await expectLater(
      find.byType(DashboardScreen),
      matchesGoldenFile('goldens/dashboard.png'),
    );
  });

  testWidgets('dashboard full layout', (tester) async {
    tester.view.physicalSize = const Size(390, 1180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpDashboard(tester);

    await expectLater(
      find.byType(DashboardScreen),
      matchesGoldenFile('goldens/dashboard_full.png'),
    );
  });
}
