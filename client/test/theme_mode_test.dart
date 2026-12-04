import 'package:client/core/di/repository_scope.dart';
import 'package:client/core/theme/app_theme.dart';
import 'package:client/data/data.dart';
import 'package:client/features/personal/personal_page.dart';
import 'package:client/features/personal/widgets/theme_picker_dialog.dart';
import 'package:client/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppColors.use(AppPalette.light));

  group('ThemeController', () {
    test('defaults to light and remembers the choice', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final controller = ThemeController();
      await controller.load();
      expect(controller.mode, ThemeMode.light);

      await controller.setMode(ThemeMode.dark);
      final reloaded = ThemeController();
      await reloaded.load();
      expect(reloaded.mode, ThemeMode.dark);
    });

    test('system mode follows the platform brightness', () {
      expect(
        ThemeController.paletteFor(ThemeMode.system, Brightness.dark),
        AppPalette.dark,
      );
      expect(
        ThemeController.paletteFor(ThemeMode.system, Brightness.light),
        AppPalette.light,
      );
      expect(
        ThemeController.paletteFor(ThemeMode.light, Brightness.dark),
        AppPalette.light,
      );
    });
  });

  test('AppTheme.forPalette switches AppColors and the Material theme', () {
    final dark = AppTheme.dark();
    expect(AppColors.cream, const Color(0xFF1D2329));
    expect(AppColors.ink, const Color(0xFFE6E4DF));
    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor, const Color(0xFF1D2329));

    final light = AppTheme.light();
    expect(AppColors.cream, const Color(0xFFEFEBE0));
    expect(light.brightness, Brightness.light);
  });

  testWidgets('the personal page opens the theme picker and switches theme', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final controller = ThemeController();
    await tester.pumpWidget(
      ThemeScope(
        controller: controller,
        child: RepositoryScope(
          repositories: AppRepositories.mock(),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: PersonalPage()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Sáng / Tối'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemePickerDialog), findsOneWidget);
    expect(find.text('Giao diện hiện tại: Sáng'), findsOneWidget);

    await tester.tap(find.text('Tối'));
    await tester.pump();
    expect(controller.mode, ThemeMode.dark);
    expect(find.text('Giao diện hiện tại: Tối'), findsOneWidget);

    await tester.tap(find.text('Theo hệ thống'));
    await tester.pump();
    expect(controller.mode, ThemeMode.system);

    await tester.tap(find.bySemanticsLabel('Đóng'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemePickerDialog), findsNothing);
  });

  group('BrutalBottomNavBar', () {
    Future<void> pumpAt(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            bottomNavigationBar: BrutalBottomNavBar(
              currentTab: BrutalNavTab.today,
              onTabSelected: (_) {},
              onAddPressed: () {},
            ),
          ),
        ),
      );
    }

    testWidgets('shows only icons in portrait', (tester) async {
      await pumpAt(tester, const Size(393, 852));
      expect(find.text('Hôm nay'), findsNothing);
      expect(find.bySemanticsLabel('Hôm nay'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows labels in landscape', (tester) async {
      await pumpAt(tester, const Size(852, 393));
      expect(find.text('Hôm nay'), findsOneWidget);
      expect(find.text('Cá nhân'), findsOneWidget);
    });
  });
}
