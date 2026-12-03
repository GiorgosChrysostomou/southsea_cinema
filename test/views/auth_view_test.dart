import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/views/auth_view.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

Future<void> pumpAuth(
    WidgetTester tester, AuthRepository authRepository) async {
  await tester.pumpWidget(
    MaterialApp(
      home: const Scaffold(body: Text('Previous screen')),
      routes: {
        '/auth': (context) => AuthView(authRepository: authRepository),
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
    final MockFirebaseAuth firebaseAuth = MockFirebaseAuth();
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: firebaseAuth);
    await pumpAuth(tester, authRepository);

    expect(find.text("Don't have an account? Sign up"), findsOneWidget);
    expect(find.byKey(const Key('auth-confirm-password')), findsNothing);
    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Already have an account? Log in'), findsOneWidget);
    expect(find.byKey(const Key('auth-confirm-password')), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(authRepository.currentUser, isNull);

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
    expect(authRepository.currentUser, isNull);

    await enterCredentials(
      tester,
      email: 'sam@example.com',
      password: 'secure1',
      confirmation: 'secure2',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(authRepository.currentUser, isNull);

    await tester.enterText(
      find.byKey(const Key('auth-confirm-password')),
      'secure1',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(authRepository.currentUser?.email, 'sam@example.com');
    expect(find.text('Previous screen'), findsOneWidget);
  });

  testWidgets('logs in and returns to the previous screen',
      (WidgetTester tester) async {
    final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
      mockUser: MockUser(email: 'sam@example.com'),
    );
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: firebaseAuth);
    await pumpAuth(tester, authRepository);
    await enterCredentials(
      tester,
      email: 'sam@example.com',
      password: 'secure1',
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(authRepository.currentUser?.email, 'sam@example.com');
    expect(find.text('Previous screen'), findsOneWidget);
  });

  testWidgets('shows Firebase authentication errors in a SnackBar',
      (WidgetTester tester) async {
    final MockFirebaseAuth firebaseAuth = MockFirebaseAuth();
    whenCalling(
      Invocation.method(
        #signInWithEmailAndPassword,
        null,
        {
          #email: 'sam@example.com',
          #password: 'secure1',
        },
      ),
    ).on(firebaseAuth).thenThrow(
          TestFirebaseAuthException(
            code: 'invalid-credential',
            message: 'Email or password is incorrect',
          ),
        );
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: firebaseAuth);
    await pumpAuth(tester, authRepository);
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

  testWidgets('drawer header displays email and signs out',
      (WidgetTester tester) async {
    final AuthRepository authRepository = AuthRepository(
      firebaseAuth: MockFirebaseAuth(
        mockUser: MockUser(email: 'sam@example.com'),
        signedIn: true,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(authRepository: authRepository),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('sam@example.com'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Not signed in'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('Google sign-in returns and shows the account email',
      (WidgetTester tester) async {
    final AuthRepository authRepository = AuthRepository(
      firebaseAuth: MockFirebaseAuth(
        mockUser: MockUser(email: 'google@example.com'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(authRepository: authRepository),
          body: const Text('Previous screen'),
        ),
        routes: {
          '/auth': (context) => AuthView(authRepository: authRepository),
        },
      ),
    );
    Navigator.of(tester.element(find.text('Previous screen')))
        .pushNamed('/auth');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();

    expect(find.text('Previous screen'), findsOneWidget);
    expect(authRepository.currentUser?.email, 'google@example.com');

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('google@example.com'), findsOneWidget);
  });
}

class TestFirebaseAuthException extends FirebaseAuthException {
  TestFirebaseAuthException({required super.code, super.message});
}
