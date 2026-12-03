import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:southsea_cinema/models/booking_item.dart';

class Booking {
  final String? id;
  final int? bookingNumber;
  final double total;
  final DateTime date;
  final List<BookingItem> items;

  Booking({
    this.id,
    this.bookingNumber,
    required this.total,
    required this.date,
    this.items = const [],
  });

  factory Booking.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final Object? rawDate = map['date'];
    final DateTime date = switch (rawDate) {
      Timestamp value => value.toDate(),
      DateTime value => value,
      String value => DateTime.parse(value),
      _ => throw FormatException('Invalid booking date: $rawDate'),
    };
    final List<dynamic> rawItems =
        map['items'] as List<dynamic>? ?? const <dynamic>[];

    return Booking(
      id: id,
      bookingNumber: (map['bookingNumber'] as num).toInt(),
      total: (map['total'] as num).toDouble(),
      date: date,
      items: rawItems
          .map(
            (Object? item) => BookingItem.fromMap(
              Map<String, dynamic>.from(item! as Map),
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bookingNumber': bookingNumber,
      'date': Timestamp.fromDate(date),
      'total': total,
      'items': items.map((BookingItem item) => item.toMap()).toList(),
    };
  }

  Booking copyWith({String? id, int? bookingNumber}) {
    return Booking(
      id: id ?? this.id,
      bookingNumber: bookingNumber ?? this.bookingNumber,
      total: total,
      date: date,
      items: items,
    );
  }

  String get formattedTotal => '£${total.toStringAsFixed(2)}';
}
