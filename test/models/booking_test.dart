import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  final DateTime date = DateTime(2026, 10, 22, 18);

  test('serializes the number, date, total and item line totals', () {
    final Booking booking = Booking(
      bookingNumber: 1001,
      total: 15,
      date: date,
      items: const [
        BookingItem(
          movieTitle: 'Dracula (1931)',
          quantity: 2,
          unitPrice: 7.5,
        ),
      ],
    );

    final Map<String, dynamic> map = booking.toMap();
    final List<Map<String, dynamic>> items =
        List<Map<String, dynamic>>.from(map['items'] as List);

    expect(map['bookingNumber'], 1001);
    expect((map['date'] as Timestamp).toDate(), date);
    expect(map['total'], 15.0);
    expect(items.single, {
      'movieTitle': 'Dracula (1931)',
      'quantity': 2,
      'unitPrice': 7.5,
      'lineTotal': 15.0,
    });
  });

  test('loads a Firestore document and its items', () {
    final Booking booking = Booking.fromMap(
      {
        'bookingNumber': 1002,
        'date': Timestamp.fromDate(date),
        'total': 22.5,
        'items': [
          {
            'movieTitle': 'Halloween (1978)',
            'quantity': 3,
            'unitPrice': 7.5,
            'lineTotal': 22.5,
          },
        ],
      },
      id: 'booking-doc',
    );

    expect(booking.id, 'booking-doc');
    expect(booking.bookingNumber, 1002);
    expect(booking.date, date);
    expect(booking.total, 22.5);
    expect(booking.items.single.movieTitle, 'Halloween (1978)');
    expect(booking.items.single.quantity, 3);
    expect(booking.items.single.unitPrice, 7.5);
    expect(booking.items.single.lineTotal, 22.5);
    expect(booking.formattedTotal, '£22.50');
  });
}
