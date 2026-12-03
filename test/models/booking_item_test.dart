import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  test('serializes item details including the line total', () {
    const BookingItem item = BookingItem(
      movieTitle: 'Dracula (1931)',
      quantity: 2,
      unitPrice: 7.5,
    );

    expect(item.lineTotal, 15.0);
    expect(item.toMap(), {
      'movieTitle': 'Dracula (1931)',
      'quantity': 2,
      'unitPrice': 7.5,
      'lineTotal': 15.0,
    });
  });

  test('loads item fields from Firestore data', () {
    final BookingItem item = BookingItem.fromMap({
      'movieTitle': 'Halloween (1978)',
      'quantity': 3,
      'unitPrice': 7,
      'lineTotal': 21,
    });

    expect(item.movieTitle, 'Halloween (1978)');
    expect(item.quantity, 3);
    expect(item.unitPrice, 7.0);
    expect(item.lineTotal, 21.0);
  });
}
