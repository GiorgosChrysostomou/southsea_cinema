import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/customer_settings.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/views/settings_view.dart';

const String testUid = 'settings-test-user';

Future<SettingsRepository> pumpSettings(
  WidgetTester tester, {
  CustomerSettings? savedSettings,
  bool signedIn = true,
}) async {
  final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
  if (savedSettings != null) {
    await firestore.collection('users').doc(testUid).set(savedSettings.toMap());
  }
  final SettingsRepository settingsRepository =
      SettingsRepository(firestore: firestore);
  final AuthRepository authRepository = AuthRepository(
    firebaseAuth: MockFirebaseAuth(
      mockUser: MockUser(uid: testUid, email: 'account@example.com'),
      signedIn: signedIn,
    ),
  );

  await tester.pumpWidget(
    MaterialApp(
      home: SettingsView(
        authRepository: authRepository,
        settingsRepository: settingsRepository,
      ),
      routes: {
        '/auth': (context) => const Scaffold(body: Text('Authentication page')),
      },
    ),
  );
  await tester.pumpAndSettle();
  return settingsRepository;
}

Future<void> tapEdit(WidgetTester tester) async {
  await tester.tap(find.text('Edit'));
  await tester.pumpAndSettle();
}

Future<void> toggleSwitch(WidgetTester tester, String title) async {
  final Finder switchFinder = find.widgetWithText(SwitchListTile, title);
  await tester.ensureVisible(switchFinder);
  await tester.pumpAndSettle();
  await tester.tap(switchFinder);
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await tester.ensureVisible(find.text('SAVE SETTINGS'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('SAVE SETTINGS'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the saved customer settings in view mode',
      (WidgetTester tester) async {
    await pumpSettings(
      tester,
      savedSettings: const CustomerSettings(
        fullName: 'Sam Example',
        address: '12 Southsea Road',
        email: 'sam@example.com',
        patronNumber: 'SC-2048',
        emailNews: true,
        darkMode: false,
      ),
    );

    expect(find.text('Full Name: Sam Example'), findsOneWidget);
    expect(find.text('Address: 12 Southsea Road'), findsOneWidget);
    expect(find.text('Email Address: sam@example.com'), findsOneWidget);
    expect(find.text('Patron Number: SC-2048'), findsOneWidget);
    expect(find.text('Receive news by email: Yes'), findsOneWidget);
    expect(find.text('Dark mode: Off'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('new users see empty profile fields and dark mode by default',
      (WidgetTester tester) async {
    final SettingsRepository repository = await pumpSettings(tester);

    expect(find.text('Full Name: '), findsOneWidget);
    expect(find.text('Address: '), findsOneWidget);
    expect(find.text('Email Address: '), findsOneWidget);
    expect(find.text('Patron Number: '), findsOneWidget);
    expect(find.text('Receive news by email: No'), findsOneWidget);
    expect(find.text('Dark mode: On'), findsOneWidget);
    expect(
      (await repository.loadSettings(testUid)).toMap(),
      const CustomerSettings().toMap(),
    );
  });

  testWidgets('cancel discards profile and switch changes',
      (WidgetTester tester) async {
    const CustomerSettings saved = CustomerSettings(
      fullName: 'Sam Example',
      address: '12 Southsea Road',
      email: 'sam@example.com',
      patronNumber: 'SC-2048',
      emailNews: true,
      darkMode: true,
    );
    final SettingsRepository repository = await pumpSettings(
      tester,
      savedSettings: saved,
    );

    await tapEdit(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Changed');
    await tester.enterText(find.byType(TextFormField).at(1), 'New address');
    await toggleSwitch(tester, 'Receive news by email');
    await toggleSwitch(tester, 'Dark mode');
    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(find.text('Full Name: Sam Example'), findsOneWidget);
    expect(find.text('Address: 12 Southsea Road'), findsOneWidget);
    expect(find.text('Receive news by email: Yes'), findsOneWidget);
    expect(find.text('Dark mode: On'), findsOneWidget);
    expect((await repository.loadSettings(testUid)).toMap(), saved.toMap());
  });

  testWidgets('saves edited profile and preferences to Firestore',
      (WidgetTester tester) async {
    final SettingsRepository repository = await pumpSettings(tester);

    await tapEdit(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Sam Example');
    await tester.enterText(
        find.byType(TextFormField).at(1), '12 Southsea Road');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'sam@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'SC-2048');
    await toggleSwitch(tester, 'Receive news by email');
    await toggleSwitch(tester, 'Dark mode');

    await tapSave(tester);

    expect(find.text('Settings saved successfully.'), findsOneWidget);
    expect(find.text('Full Name: Sam Example'), findsOneWidget);
    expect(find.text('Address: 12 Southsea Road'), findsOneWidget);
    expect(find.text('Email Address: sam@example.com'), findsOneWidget);
    expect(find.text('Patron Number: SC-2048'), findsOneWidget);
    expect(find.text('Receive news by email: Yes'), findsOneWidget);
    expect(find.text('Dark mode: Off'), findsOneWidget);
    expect(
      (await repository.loadSettings(testUid)).toMap(),
      const CustomerSettings(
        fullName: 'Sam Example',
        address: '12 Southsea Road',
        email: 'sam@example.com',
        patronNumber: 'SC-2048',
        emailNews: true,
        darkMode: false,
      ).toMap(),
    );
  });
}
