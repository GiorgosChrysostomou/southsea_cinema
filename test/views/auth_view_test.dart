import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/views/auth_view.dart';

import '../helpers/fake_firebase_auth.dart';

Future<void> pumpAuth(WidgetTester tester, FakeFirebaseAuth auth) async {
  await tester.pumpWidget(
    MaterialApp(
      home: const Scaffold(body: Text('Previous screen')),
      routes: {
        '/auth': (context) => AuthView(auth: auth),
      },
    ),
  );
  Navigator.of(tester.element(find.text('Previous screen'))).pushNamed('/auth');
  await tester.pumpAndSettle();
}

Future<void> enterCredentials(
  WidgetTester tester, {
  required String email,
  required String password,
  String? confirmation,
}) async {
  await tester.enterText(find.byKey(const Key('auth-email')), email);
  await tester.enterText(find.byKey(const Key('auth-password')), password);
  if (confirmation != null) {
    await tester.enterText(
      find.byKey(const Key('auth-confirm-password')),
      confirmation,
    );
  }
}

void main() {
  testWidgets('toggles auth modes and validates sign-up fields',
      (WidgetTester tester) async {
    final FakeFirebaseAuth auth = FakeFirebaseAuth();
    await pumpAuth(tester, auth);

    expect(find.text("Don't have an account? Sign up"), findsOneWidget);
    expect(find.byKey(const Key('auth-confirm-password')), findsNothing);

    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Already have an account? Log in'), findsOneWidget);
    expect(find.byKey(const Key('auth-confirm-password')), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(auth.signUpCalls, 0);

    await enterCredentials(
      tester,
      email: 'not-an-email',
      password: 'short',
      confirmation: 'short',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsNothing);
    expect(auth.signUpCalls, 0);

    await enterCredentials(
      tester,
      email: 'sam@example.com',
      password: 'secure1',
      confirmation: 'secure2',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(auth.signUpCalls, 0);

    await tester.enterText(
      find.byKey(const Key('auth-confirm-password')),
      'secure1',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(auth.signUpCalls, 1);
    expect(auth.lastEmail, 'sam@example.com');
    expect(auth.lastPassword, 'secure1');
    expect(find.text('Previous screen'), findsOneWidget);
  });

  testWidgets('logs in and returns to the previous screen',
      (WidgetTester tester) async {
    final FakeFirebaseAuth auth = FakeFirebaseAuth();
    await pumpAuth(tester, auth);
    await enterCredentials(
      tester,
      email: 'sam@example.com',
      password: 'secure1',
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(auth.signInCalls, 1);
    expect(auth.lastEmail, 'sam@example.com');
    expect(auth.lastPassword, 'secure1');
    expect(find.text('Previous screen'), findsOneWidget);
  });

  testWidgets('shows Firebase authentication errors in a SnackBar',
      (WidgetTester tester) async {
    final FakeFirebaseAuth auth = FakeFirebaseAuth()
      ..signInError = FakeFirebaseAuthException(
        code: 'invalid-credential',
        message: 'Email or password is incorrect',
      );
    await pumpAuth(tester, auth);
    await enterCredentials(
      tester,
      email: 'sam@example.com',
      password: 'secure1',
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Email or password is incorrect'),
      findsOneWidget,
    );
    expect(find.byType(AuthView), findsOneWidget);
  });
}
