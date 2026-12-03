import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/views/auth_view.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

import '../helpers/fake_firebase_auth.dart';

void main() {
  testWidgets('close button dismisses the navigation drawer',
      (WidgetTester tester) async {
    final FakeFirebaseAuth auth = FakeFirebaseAuth();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(auth: auth),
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
    final FakeFirebaseAuth auth = FakeFirebaseAuth();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(auth: auth),
        ),
        routes: {
          '/auth': (context) => AuthView(auth: auth),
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
    final FakeFirebaseAuth auth = FakeFirebaseAuth(
      initialUser: FakeAuthUser('sam@example.com'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Cinema')),
          drawer: NavDrawer(auth: auth),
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
