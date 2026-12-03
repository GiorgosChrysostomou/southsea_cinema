import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/bookings_repository.dart';

Booking bookingAt(DateTime date, {int quantity = 2}) {
  return Booking(
    total: quantity * 7.5,
    date: date,
    items: [
      BookingItem(
        movieTitle: 'Dracula (1931)',
        quantity: quantity,
        unitPrice: 7.5,
      ),
    ],
  );
}

void main() {
  group('BookingsRepository', () {
    test('saves the booking and item details under the user', () async {
      final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
      final BookingsRepository repository =
          BookingsRepository(firestore: firestore);
      final DateTime date = DateTime(2026, 12, 3, 21, 30);

      final Booking saved =
          await repository.saveBooking('customer-a', bookingAt(date));
      final DocumentSnapshot<Map<String, dynamic>> document = await firestore
          .collection('users')
          .doc('customer-a')
          .collection('bookings')
          .doc(saved.id)
          .get();
      final Map<String, dynamic> data = document.data()!;
      final Map<String, dynamic> item =
          Map<String, dynamic>.from((data['items'] as List).single as Map);

      expect(saved.bookingNumber, 1001);
      expect(saved.id, isNotEmpty);
      expect(document.exists, isTrue);
      expect(data['bookingNumber'], 1001);
      expect((data['date'] as Timestamp).toDate(), date);
      expect(data['total'], 15.0);
      expect(item['movieTitle'], 'Dracula (1931)');
      expect(item['quantity'], 2);
      expect(item['unitPrice'], 7.5);
      expect(item['lineTotal'], 15.0);
    });

    test("loads only the user's bookings in newest-first order", () async {
      final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
      final BookingsRepository repository =
          BookingsRepository(firestore: firestore);
      await repository.saveBooking(
        'customer-a',
        bookingAt(DateTime(2026, 12, 1)),
      );
      await repository.saveBooking(
        'customer-a',
        bookingAt(DateTime(2026, 12, 3), quantity: 3),
      );
      await repository.saveBooking(
        'customer-b',
        bookingAt(DateTime(2026, 12, 4)),
      );

      final List<Booking> bookings = await repository.getBookings('customer-a');

      expect(bookings, hasLength(2));
      expect(bookings.map((Booking booking) => booking.bookingNumber), [
        1002,
        1001,
      ]);
      expect(bookings.first.date, DateTime(2026, 12, 3));
      expect(bookings.first.total, 22.5);
      expect(bookings.first.items.single.lineTotal, 22.5);
    });

    test('numbers bookings independently for each user', () async {
      final BookingsRepository repository =
          BookingsRepository(firestore: FakeFirebaseFirestore());

      final Booking first =
          await repository.saveBooking('customer-a', bookingAt(DateTime(2026)));
      final Booking second =
          await repository.saveBooking('customer-a', bookingAt(DateTime(2026)));
      final Booking otherUser =
          await repository.saveBooking('customer-b', bookingAt(DateTime(2026)));

      expect(first.bookingNumber, 1001);
      expect(second.bookingNumber, 1002);
      expect(otherUser.bookingNumber, 1001);
    });
  });
}
