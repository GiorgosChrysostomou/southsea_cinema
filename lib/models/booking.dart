import 'package:southsea_cinema/models/booking_item.dart';

class Booking {
  final int? id;
  final String bookingNumber;
  final String summary;
  final double total;
  final DateTime date;
  final List<BookingItem> items;

  Booking({
    this.id,
    required this.bookingNumber,
    required this.summary,
    required this.total,
    required this.date,
    this.items = const [],
  });

  factory Booking.fromMap(
    Map<String, dynamic> map, {
    List<BookingItem> items = const [],
  }) {
    return Booking(
      id: map['id'] as int?,
      bookingNumber: map['bookingNumber'] as String,
      summary: map['summary'] as String,
      total: (map['total'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      items: items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bookingNumber': bookingNumber,
      'summary': summary,
      'total': total,
      'date': date.toIso8601String(),
    };
  }

  String get formattedTotal => '£${total.toStringAsFixed(2)}';
}
