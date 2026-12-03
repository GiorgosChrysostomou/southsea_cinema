import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/repositories/bookings_repository.dart';
import 'package:southsea_cinema/views/basket_view.dart';

const String userId = 'basket-customer';

class BasketHarness {
  final FakeFirebaseFirestore firestore;
  final MockFirebaseAuth firebaseAuth;
  final BookingsRepository bookingsRepository;
  final AuthRepository authRepository;

  BasketHarness({
    required this.firestore,
    required this.firebaseAuth,
    required this.bookingsRepository,
    required this.authRepository,
  });
}

Movie movie({
  String id = 'batman',
  String title = 'The Batman',
  double ticketPrice = 10,
}) {
  return Movie(
    id: id,
    title: title,
    synopsis: 'A superhero film',
    ageRating: '12A',
    runtime: '2h 56m',
    screeningTime: '18:00',
    ticketPrice: ticketPrice,
    posterPath: 'assets/images/batman.jpg',
  );
}

Booking savedBooking({
  required int number,
  required DateTime date,
  String title = 'The Batman',
}) {
  return Booking(
    bookingNumber: number,
    total: 20,
    date: date,
    items: [
      BookingItem(movieTitle: title, quantity: 2, unitPrice: 10),
    ],
  );
}

Future<BasketHarness> pumpBasket(
  WidgetTester tester, {
  bool signedIn = false,
  List<Booking> initialBookings = const [],
}) async {
  final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
  final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
    mockUser: MockUser(uid: userId, email: 'basket@example.com'),
    signedIn: signedIn,
  );
  final AuthRepository authRepository =
      AuthRepository(firebaseAuth: firebaseAuth);
  final BookingsRepository bookingsRepository =
      BookingsRepository(firestore: firestore);
  for (final Booking booking in initialBookings) {
    await bookingsRepository.saveBooking(userId, booking);
  }

  await tester.pumpWidget(
    MaterialApp(
      home: BasketView(
        bookingsRepository: bookingsRepository,
        authRepository: authRepository,
      ),
      routes: {
        '/auth': (context) => const Scaffold(body: Text('Authentication page')),
      },
    ),
  );
  await tester.pumpAndSettle();

  return BasketHarness(
    firestore: firestore,
    firebaseAuth: firebaseAuth,
    bookingsRepository: bookingsRepository,
    authRepository: authRepository,
  );
}

Future<void> tapCheckout(WidgetTester tester) async {
  await tester.ensureVisible(find.text('CHECKOUT'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('CHECKOUT'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    basketRepository.clearBasket();
  });

  testWidgets('shows basket and login prompt while signed out',
      (WidgetTester tester) async {
    basketRepository.addTicket(movie(), quantity: 2);

    await pumpBasket(tester);

    expect(find.text('The Batman'), findsOneWidget);
    expect(find.text('2 ticket(s) x £10.00\nTotal: £20.00'), findsOneWidget);
    expect(find.text('Total: £20.00'), findsOneWidget);
    expect(find.text('Log in to book tickets'), findsOneWidget);
    expect(find.text('LOG IN'), findsOneWidget);
    expect(find.text('CHECKOUT'), findsNothing);
    expect(find.text('Past Bookings'), findsNothing);

    await tester.tap(find.text('LOG IN'));
    await tester.pumpAndSettle();
    expect(find.text('Authentication page'), findsOneWidget);
  });

  testWidgets('signed-in customer sees their past bookings and item totals',
      (WidgetTester tester) async {
    basketRepository.addTicket(movie(), quantity: 1);
    final Booking previousBooking = savedBooking(
      number: 1001,
      date: DateTime(2026, 12, 1, 18),
    );
    final BasketHarness harness = await pumpBasket(
      tester,
      signedIn: true,
      initialBookings: [previousBooking],
    );
    await harness.bookingsRepository.saveBooking(
      'another-customer',
      savedBooking(number: 1001, date: DateTime(2026, 12, 2), title: 'Alien'),
    );

    expect(find.text('CHECKOUT'), findsOneWidget);
    expect(find.text('Past Bookings'), findsOneWidget);
    expect(find.text('Booking 1001'), findsOneWidget);
    expect(
      find.textContaining('The Batman: 2 x £10.00 each = £20.00'),
      findsOneWidget,
    );
    expect(find.textContaining('Total: £20.00'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
  });

  testWidgets('checkout saves the booking, empties the basket and confirms',
      (WidgetTester tester) async {
    basketRepository.addTicket(movie(), quantity: 2);
    basketRepository.addTicket(
      movie(id: 'dune', title: 'Dune', ticketPrice: 8),
      quantity: 1,
    );
    final BasketHarness harness = await pumpBasket(tester, signedIn: true);

    await tapCheckout(tester);

    expect(find.text('Booking 1001 confirmed'), findsOneWidget);
    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(basketRepository.items, isEmpty);
    final List<Booking> bookings =
        await harness.bookingsRepository.getBookings(userId);
    expect(bookings, hasLength(1));
    expect(bookings.single.bookingNumber, 1001);
    expect(bookings.single.total, 28.0);
    expect(bookings.single.items, hasLength(2));
    expect(bookings.single.items[0].movieTitle, 'The Batman');
    expect(bookings.single.items[0].quantity, 2);
    expect(bookings.single.items[0].unitPrice, 10.0);
    expect(bookings.single.items[0].lineTotal, 20.0);
    expect(bookings.single.items[1].movieTitle, 'Dune');
    expect(bookings.single.items[1].lineTotal, 8.0);
  });

  testWidgets('logout clears basket and hides past bookings',
      (WidgetTester tester) async {
    basketRepository.addTicket(movie(), quantity: 1);
    await pumpBasket(
      tester,
      signedIn: true,
      initialBookings: [
        savedBooking(number: 1001, date: DateTime(2026, 12, 1)),
      ],
    );

    expect(find.text('Past Bookings'), findsOneWidget);
    expect(find.text('Booking 1001'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(basketRepository.items, isEmpty);
    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.text('Past Bookings'), findsNothing);
    expect(find.text('Log in to book tickets'), findsNothing);
  });

  testWidgets('clear and delete actions still update the in-memory basket',
      (WidgetTester tester) async {
    basketRepository.addTicket(movie(), quantity: 2);
    basketRepository.addTicket(
      movie(id: 'dune', title: 'Dune', ticketPrice: 8),
      quantity: 1,
    );
    await pumpBasket(tester);

    await tester.tap(find.byKey(const Key('delete-batman')));
    await tester.pumpAndSettle();
    expect(basketRepository.total, 8.0);
    expect(find.text('The Batman'), findsNothing);

    await tester.tap(find.text('CLEAR BASKET'));
    await tester.pumpAndSettle();
    expect(basketRepository.items, isEmpty);
    expect(find.text('Your basket is empty'), findsOneWidget);
  });
}
