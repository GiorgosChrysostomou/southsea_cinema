import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/views/settings_view.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

Future<void> pumpSettings(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SettingsView(
        isDarkMode: true,
        onDarkModeChanged: _ignoreDarkModeChange,
        authRepository: AuthRepository(firebaseAuth: MockFirebaseAuth()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _ignoreDarkModeChange(bool value) async {}

Future<void> tapSave(WidgetTester tester) async {
  await tester.ensureVisible(find.text('SAVE CHANGES'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('SAVE CHANGES'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('Settings form displays all fields', (WidgetTester tester) async {
    await pumpSettings(tester);

    expect(find.text('Customer Profile'), findsOneWidget);
    expect(find.text('First Name'), findsOneWidget);
    expect(find.text('Last Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Email me cinema news'), findsOneWidget);
    expect(find.text('SAVE CHANGES'), findsOneWidget);
  });

  testWidgets('Empty form displays validation errors',
      (WidgetTester tester) async {
    await pumpSettings(tester);

    await tester.ensureVisible(find.text('SAVE CHANGES'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE CHANGES'));
    await tester.pump();

    expect(find.text('Please enter your first name'), findsOneWidget);
    expect(find.text('Please enter your last name'), findsOneWidget);
    expect(find.text('Please enter a valid email address'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
  });

  testWidgets('Empty preferences leave the form empty and news off',
      (WidgetTester tester) async {
    await pumpSettings(tester);

    final Finder fields = find.byType(TextFormField);
    for (int i = 0; i < 4; i++) {
      final TextFormField field = tester.widget<TextFormField>(fields.at(i));
      expect(field.controller!.text, isEmpty);
    }

    final SwitchListTile newsSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Email me cinema news'),
    );
    expect(newsSwitch.value, isFalse);

    final SwitchListTile darkModeSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Dark mode'),
    );
    expect(darkModeSwitch.value, isTrue);
  });

  testWidgets('Saved profile is loaded when the page opens',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
      profileFirstNameKey: 'Sam',
      profileLastNameKey: 'Example',
      profileEmailKey: 'sam.example@example.com',
      profilePhoneKey: '07700 900123',
      profileEmailNewsKey: true,
    });

    await pumpSettings(tester);

    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Example'), findsOneWidget);
    expect(find.text('sam.example@example.com'), findsOneWidget);
    expect(find.text('07700 900123'), findsOneWidget);

    final SwitchListTile newsSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Email me cinema news'),
    );
    expect(newsSwitch.value, isTrue);
  });

  testWidgets('Shows a message when the appearance setting cannot be saved',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsView(
          isDarkMode: true,
          onDarkModeChanged: (_) async {
            throw StateError('preference write failed');
          },
          authRepository: AuthRepository(firebaseAuth: MockFirebaseAuth()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder darkModeSwitch =
        find.widgetWithText(SwitchListTile, 'Dark mode');
    await tester.ensureVisible(darkModeSwitch);
    await tester.tap(darkModeSwitch);
    await tester.pumpAndSettle();

    expect(find.text('Could not save appearance setting.'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(darkModeSwitch).value, isTrue);
  });

  testWidgets('Saving stores the profile under the named keys',
      (WidgetTester tester) async {
    await pumpSettings(tester);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sam');
    await tester.enterText(fields.at(1), 'Example');
    await tester.enterText(fields.at(2), 'sam.example@example.com');
    await tester.enterText(fields.at(3), '07700 900123');

    final Finder newsSwitchFinder =
        find.widgetWithText(SwitchListTile, 'Email me cinema news');
    await tester.ensureVisible(newsSwitchFinder);
    await tester.pumpAndSettle();
    await tester.tap(newsSwitchFinder);
    await tester.pumpAndSettle();

    await tapSave(tester);

    expect(find.text('Profile updated successfully!'), findsOneWidget);

    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    expect(await prefs.getString(profileFirstNameKey), 'Sam');
    expect(await prefs.getString(profileLastNameKey), 'Example');
    expect(await prefs.getString(profileEmailKey), 'sam.example@example.com');
    expect(await prefs.getString(profilePhoneKey), '07700 900123');
    expect(await prefs.getBool(profileEmailNewsKey), isTrue);
  });

  testWidgets('Editing saved values and saving updates the stored profile',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
      profileFirstNameKey: 'Sam',
      profileLastNameKey: 'Example',
      profileEmailKey: 'sam.example@example.com',
      profilePhoneKey: '07700 900123',
      profileEmailNewsKey: true,
    });

    await pumpSettings(tester);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex');
    await tester.enterText(fields.at(2), 'alex.example@example.com');

    final Finder newsSwitch =
        find.widgetWithText(SwitchListTile, 'Email me cinema news');
    await tester.ensureVisible(newsSwitch);
    await tester.pumpAndSettle();
    await tester.tap(newsSwitch);
    await tester.pumpAndSettle();

    await tapSave(tester);

    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    expect(await prefs.getString(profileFirstNameKey), 'Alex');
    expect(await prefs.getString(profileLastNameKey), 'Example');
    expect(await prefs.getString(profileEmailKey), 'alex.example@example.com');
    expect(await prefs.getString(profilePhoneKey), '07700 900123');
    expect(await prefs.getBool(profileEmailNewsKey), isFalse);
  });

  testWidgets('Saved profile is still there when the form is reopened',
      (WidgetTester tester) async {
    await pumpSettings(tester);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sam');
    await tester.enterText(fields.at(1), 'Example');
    await tester.enterText(fields.at(2), 'sam.example@example.com');
    await tester.enterText(fields.at(3), '07700 900123');

    final Finder newsSwitch =
        find.widgetWithText(SwitchListTile, 'Email me cinema news');
    await tester.ensureVisible(newsSwitch);
    await tester.pumpAndSettle();
    await tester.tap(newsSwitch);
    await tester.pumpAndSettle();

    await tapSave(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    await pumpSettings(tester);

    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Example'), findsOneWidget);
    expect(find.text('sam.example@example.com'), findsOneWidget);
    expect(find.text('07700 900123'), findsOneWidget);

    final SwitchListTile newsSwitchTile = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Email me cinema news'),
    );
    expect(newsSwitchTile.value, isTrue);
  });
}
