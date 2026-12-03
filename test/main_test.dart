import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/main.dart' as app;
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/views/auth_view.dart';

import 'helpers/movie_fixtures.dart';

Future<app.SouthseaCinemaApp> buildApp(
  AuthRepository authRepository,
) async {
  final FakeFirebaseFirestore firestore = await seededMovieFirestore();
  return app.SouthseaCinemaApp(
    authRepository: authRepository,
    movieRepository: MovieRepository(firestore: firestore),
  );
}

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
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('app opens its authentication route',
      (WidgetTester tester) async {
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    await tester.pumpWidget(
      await buildApp(authRepository),
    );
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text(appTitle), findsOneWidget);

    Navigator.of(tester.element(find.text(appTitle))).pushNamed('/auth');
    await tester.pumpAndSettle();

    expect(find.byType(AuthView), findsOneWidget);
    expect(find.text('Log in'), findsWidgets);
  });

  testWidgets('dark mode switch changes between dark and light themes',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      await buildApp(
        AuthRepository(firebaseAuth: MockFirebaseAuth()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final MaterialApp materialApp =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(currentThemeMode(tester), ThemeMode.dark);
    expect(materialApp.theme!.colorScheme.primary, cinemaBrand);
    expect(materialApp.darkTheme!.colorScheme.primary, cinemaBrand);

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
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    await tester.pumpWidget(
      await buildApp(authRepository),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(currentThemeMode(tester), ThemeMode.dark);

    await openSettings(tester);
    await toggleDarkMode(tester);
    expect(currentThemeMode(tester), ThemeMode.light);
    expect(
      await SharedPreferencesAsync().getBool(app.darkModePreferenceKey),
      isFalse,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      await buildApp(authRepository),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(currentThemeMode(tester), ThemeMode.light);
  });

  testWidgets('basket route loads saved bookings', (WidgetTester tester) async {
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    final String? bookingNumber = await tester.runAsync(() async {
      final String number = await cinemaDatabase.getNextBookingNumber();
      await cinemaDatabase.saveBooking(
        Booking(
          bookingNumber: number,
          summary: '1 x Coverage Test Film',
          total: 3.25,
          date: DateTime(2026, 12, 3, 22),
        ),
      );
      return number;
    });
    expect(bookingNumber, isNotNull);

    try {
      await tester.pumpWidget(
        await buildApp(authRepository),
      );
      await tester.pump(const Duration(milliseconds: 500));

      Navigator.of(tester.element(find.text(appTitle))).pushNamed('/basket');
      await tester.pump();
      await tester.runAsync(cinemaDatabase.getAllBookings);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('My Basket'), findsOneWidget);
      expect(find.text('Past Bookings'), findsOneWidget);
      expect(find.text('Booking $bookingNumber'), findsOneWidget);
      expect(find.textContaining('1 x Coverage Test Film'), findsOneWidget);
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
