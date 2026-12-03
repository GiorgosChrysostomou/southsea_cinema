import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/main.dart';

Future<void> openSettings(WidgetTester tester) async {
  Navigator.of(tester.element(find.text(appTitle))).pushNamed('/settings');
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> toggleDarkMode(WidgetTester tester) async {
  final Finder darkModeSwitch =
      find.widgetWithText(SwitchListTile, 'Dark mode');
  await tester.ensureVisible(darkModeSwitch);
  await tester.tap(darkModeSwitch);
  await tester.pump(const Duration(milliseconds: 500));
}

ThemeMode currentThemeMode(WidgetTester tester) {
  return tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('dark mode switch changes between dark and light themes',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pump(const Duration(milliseconds: 500));

    final MaterialApp app =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(currentThemeMode(tester), ThemeMode.dark);
    expect(app.theme!.colorScheme.primary, cinemaBrand);
    expect(app.darkTheme!.colorScheme.primary, cinemaBrand);

    await openSettings(tester);

    final Finder darkModeSwitch =
        find.widgetWithText(SwitchListTile, 'Dark mode');
    expect(tester.widget<SwitchListTile>(darkModeSwitch).value, isTrue);

    await toggleDarkMode(tester);
    expect(currentThemeMode(tester), ThemeMode.light);
    expect(
      tester.widget<SwitchListTile>(darkModeSwitch).value,
      isFalse,
    );

    await toggleDarkMode(tester);
    expect(currentThemeMode(tester), ThemeMode.dark);
    expect(tester.widget<SwitchListTile>(darkModeSwitch).value, isTrue);
  });

  testWidgets('loads the saved theme after the app restarts',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pump(const Duration(milliseconds: 500));
    expect(currentThemeMode(tester), ThemeMode.dark);

    await openSettings(tester);
    await toggleDarkMode(tester);
    expect(currentThemeMode(tester), ThemeMode.light);
    expect(
      await SharedPreferencesAsync().getBool(darkModePreferenceKey),
      isFalse,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(currentThemeMode(tester), ThemeMode.light);
  });
}
