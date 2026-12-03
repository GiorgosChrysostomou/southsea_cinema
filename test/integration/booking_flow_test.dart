import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

import '../helpers/fake_cinema_database.dart';
import '../helpers/movie_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    basketRepository.clearBasket();
  });

  group('Booking flow with films from Firestore', () {
    test('add, remove and checkout work on repository level', () async {
      final FakeFirebaseFirestore firestore = await seededMovieFirestore();
      final List<Movie> movies =
          await MovieRepository(firestore: firestore).loadMoviesFromFirestore();
      final Movie dracula = movies[0];
      final Movie halloween = movies[1];

      basketRepository.addTicket(dracula, quantity: 3);
      basketRepository.addTicket(halloween, quantity: 1);

      expect(basketRepository.totalTickets, 4);
      expect(basketRepository.total, 30.0);

      basketRepository.removeTicket(dracula, quantity: 1);

      expect(basketRepository.totalTickets, 3);
      expect(basketRepository.total, 22.5);

      basketRepository.clearBasket();

      expect(basketRepository.items, isEmpty);
      expect(basketRepository.totalTickets, 0);
    });

    testWidgets('add tickets, remove one film and check out',
        (WidgetTester tester) async {
      final FakeCinemaDatabase database = FakeCinemaDatabase();
      final AuthRepository authRepository =
          AuthRepository(firebaseAuth: MockFirebaseAuth());

      final FakeFirebaseFirestore firestore = await seededMovieFirestore();
      final MovieRepository movieRepository =
          MovieRepository(firestore: firestore);
      final List<Movie> movies = (await tester.runAsync(
        movieRepository.loadMoviesFromFirestore,
      ))!;

      await tester.pumpWidget(
        MaterialApp(
          home: HomeView(
            repository: movieRepository,
            authRepository: authRepository,
          ),
          routes: {
            '/basket': (context) => BasketView(
                  database: database,
                  authRepository: authRepository,
                ),
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('BOOK TICKETS').at(0));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2').last);
      await tester.pumpAndSettle();
      final Finder addButton1 =
          find.widgetWithText(ElevatedButton, 'ADD TO ORDER');
      await tester.ensureVisible(addButton1);
      await tester.pumpAndSettle();
      await tester.tap(addButton1);
      await tester.pump();

      expect(
          find.text('Added 2 tickets for ${movies[0].title}'), findsOneWidget);
      expect(basketRepository.totalTickets, 2);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BOOK TICKETS').at(1));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1').last);
      await tester.pumpAndSettle();
      final Finder addButton2 =
          find.widgetWithText(ElevatedButton, 'ADD TO ORDER');
      await tester.ensureVisible(addButton2);
      await tester.pumpAndSettle();
      await tester.tap(addButton2);
      await tester.pump();

      expect(basketRepository.totalTickets, 3);
      expect(basketRepository.total, 22.5);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Basket'));
      await tester.pumpAndSettle();

      expect(find.text(movies[0].title), findsOneWidget);
      expect(find.text(movies[1].title), findsOneWidget);
      expect(find.text('Total: £22.50'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete).first);
      await tester.pumpAndSettle();

      expect(find.text(movies[0].title), findsNothing);
      expect(find.text(movies[1].title), findsOneWidget);
      expect(basketRepository.totalTickets, 1);
      expect(find.text('Total: £7.50'), findsOneWidget);

      await tester.ensureVisible(find.text('CHECKOUT'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CHECKOUT'));
      await tester.pumpAndSettle();

      expect(find.text('Booking SC-0001 confirmed'), findsOneWidget);
      expect(find.text('Your basket is empty'), findsOneWidget);
      expect(basketRepository.items, isEmpty);
      expect(basketRepository.total, 0.0);

      expect(database.saved.length, 1);
      expect(database.saved.first.summary, '1 x ${movies[1].title}');
      expect(database.saved.first.total, 7.5);
      expect(database.saved.first.items, hasLength(1));
      expect(database.saved.first.items.single.movieTitle, movies[1].title);
      expect(database.saved.first.items.single.quantity, 1);
      expect(database.saved.first.items.single.unitPrice, 7.5);
    });
  });
}
