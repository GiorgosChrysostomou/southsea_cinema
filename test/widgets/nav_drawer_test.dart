import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/views/auth_view.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

void main() {
  testWidgets('close button dismisses the navigation drawer',
      (WidgetTester tester) async {
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(authRepository: authRepository),
          body: const Text('Home content'),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('My Basket'), findsOneWidget);
    expect(find.text('Not signed in'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('My Basket'), findsNothing);
    expect(find.text('Home content'), findsOneWidget);
  });

  testWidgets('signed-out account button opens authentication',
      (WidgetTester tester) async {
    final AuthRepository authRepository =
        AuthRepository(firebaseAuth: MockFirebaseAuth());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(authRepository: authRepository),
        ),
        routes: {
          '/auth': (context) => AuthView(authRepository: authRepository),
        },
      ),
    );

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthView), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('signed-in account displays email and signs out',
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
}
