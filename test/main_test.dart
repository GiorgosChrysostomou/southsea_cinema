import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/main.dart' as app;
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/customer_settings.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/views/auth_view.dart';

import 'helpers/movie_fixtures.dart';

const String testUid = 'signed-in-customer';

Future<app.SouthseaCinemaApp> buildApp(
  AuthRepository authRepository, {
  SettingsRepository? settingsRepository,
}) async {
  final FakeFirebaseFirestore moviesFirestore = await seededMovieFirestore();
  return app.SouthseaCinemaApp(
    authRepository: authRepository,
    movieRepository: MovieRepository(firestore: moviesFirestore),
    settingsRepository: settingsRepository ??
        SettingsRepository(firestore: FakeFirebaseFirestore()),
  );
}

Future<SettingsRepository> seededSettingsRepository(
  CustomerSettings settings,
) async {
  final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
  await firestore.collection('users').doc(testUid).set(settings.toMap());
  return SettingsRepository(firestore: firestore);
}

AuthRepository signedInAuthRepository() {
  return AuthRepository(
    firebaseAuth: MockFirebaseAuth(
      mockUser: MockUser(uid: testUid, email: 'sam@example.com'),
      signedIn: true,
    ),
  );
}

Future<void> openSettings(WidgetTester tester) async {
  Navigator.of(tester.element(find.text(appTitle))).pushNamed('/settings');
  await tester.pumpAndSettle();
}

ThemeMode currentThemeMode(WidgetTester tester) {
  return tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('app opens its authentication route',
      (WidgetTester tester) async {
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    await tester.pumpWidget(await buildApp(authRepository));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text(appTitle), findsOneWidget);

    Navigator.of(tester.element(find.text(appTitle))).pushNamed('/auth');
    await tester.pumpAndSettle();

    expect(find.byType(AuthView), findsOneWidget);
    expect(find.text('Log in'), findsWidgets);
  });

  testWidgets('loads the signed-in user theme from Firestore',
      (WidgetTester tester) async {
    final SettingsRepository settingsRepository =
        await seededSettingsRepository(
      const CustomerSettings(
        fullName: 'Sam Example',
        darkMode: false,
      ),
    );
    await tester.pumpWidget(
      await buildApp(
        signedInAuthRepository(),
        settingsRepository: settingsRepository,
      ),
    );
    await tester.pumpAndSettle();

    expect(currentThemeMode(tester), ThemeMode.light);
    expect(find.text('Dracula (1931) (PG)'), findsOneWidget);
  });

  testWidgets('saving settings changes the theme across app routes',
      (WidgetTester tester) async {
    final SettingsRepository settingsRepository =
        await seededSettingsRepository(
      const CustomerSettings(
        fullName: 'Sam Example',
        address: '12 Southsea Road',
        email: 'sam@example.com',
        patronNumber: 'SC-2048',
        darkMode: true,
      ),
    );
    await tester.pumpWidget(
      await buildApp(
        signedInAuthRepository(),
        settingsRepository: settingsRepository,
      ),
    );
    await tester.pumpAndSettle();

    expect(currentThemeMode(tester), ThemeMode.dark);
    final MaterialApp materialApp =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme!.colorScheme.primary, cinemaBrand);
    expect(materialApp.darkTheme!.colorScheme.primary, cinemaBrand);

    await openSettings(tester);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    final Finder darkModeSwitch =
        find.widgetWithText(SwitchListTile, 'Dark mode');
    expect(tester.widget<SwitchListTile>(darkModeSwitch).value, isTrue);
    await tester.ensureVisible(darkModeSwitch);
    await tester.tap(darkModeSwitch);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pumpAndSettle();

    expect(find.text('Settings saved successfully.'), findsOneWidget);
    expect(currentThemeMode(tester), ThemeMode.light);
    expect(find.text('Dark mode: Off'), findsOneWidget);
    expect(
      (await settingsRepository.loadSettings(testUid)).darkMode,
      isFalse,
    );

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(currentThemeMode(tester), ThemeMode.light);
  });

  testWidgets('logging out clears settings and resets the theme',
      (WidgetTester tester) async {
    final AuthRepository authRepository = signedInAuthRepository();
    final SettingsRepository settingsRepository =
        await seededSettingsRepository(
      const CustomerSettings(
        fullName: 'Sam Example',
        email: 'sam@example.com',
        darkMode: false,
      ),
    );
    await tester.pumpWidget(
      await buildApp(
        authRepository,
        settingsRepository: settingsRepository,
      ),
    );
    await tester.pumpAndSettle();

    await openSettings(tester);
    expect(currentThemeMode(tester), ThemeMode.light);
    expect(find.text('Full Name: Sam Example'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(currentThemeMode(tester), ThemeMode.dark);
    expect(find.text('LOG IN'), findsOneWidget);
    expect(find.text('Full Name: Sam Example'), findsNothing);

    await tester.tap(find.text('LOG IN'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthView), findsOneWidget);
  });

  testWidgets('basket route loads saved bookings', (WidgetTester tester) async {
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    final String? bookingNumber = await tester.runAsync(() async {
      final String number = await cinemaDatabase.getNextBookingNumber();
      await cinemaDatabase.saveBooking(
        Booking(
          bookingNumber: number,
          summary: '1 x Settings Test Film',
          total: 3.25,
          date: DateTime(2026, 12, 3, 22),
        ),
      );
      return number;
    });
    expect(bookingNumber, isNotNull);

    try {
      await tester.pumpWidget(await buildApp(authRepository));
      await tester.pumpAndSettle();

      Navigator.of(tester.element(find.text(appTitle))).pushNamed('/basket');
      await tester.pump();
      await tester.runAsync(cinemaDatabase.getAllBookings);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('My Basket'), findsOneWidget);
      expect(find.text('Past Bookings'), findsOneWidget);
      expect(find.text('Booking $bookingNumber'), findsOneWidget);
      expect(find.textContaining('1 x Settings Test Film'), findsOneWidget);
      expect(find.text('Could not load bookings'), findsNothing);
    } finally {
      await tester.runAsync(() async {
        final database = await cinemaDatabase.database;
        await database.delete(
          CinemaDatabase.bookingTable,
          where: 'bookingNumber = ?',
          whereArgs: [bookingNumber],
        );
        await cinemaDatabase.close();
      });
    }
  });
}
