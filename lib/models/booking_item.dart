class BookingItem {
  final int? id;
  final int? bookingId;
  final String movieTitle;
  final int quantity;
  final double unitPrice;

  BookingItem({
    this.id,
    this.bookingId,
    required this.movieTitle,
    required this.quantity,
    required this.unitPrice,
  });

  factory BookingItem.fromMap(Map<String, dynamic> map) {
    return BookingItem(
      id: map['id'] as int?,
      bookingId: map['booking_id'] as int?,
      movieTitle: map['movie_title'] as String,
      quantity: map['quantity'] as int,
      unitPrice: (map['unit_price'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap({int? bookingId}) {
    return {
      'id': id,
      'booking_id': bookingId ?? this.bookingId,
      'movie_title': movieTitle,
      'quantity': quantity,
      'unit_price': unitPrice,
    };
  }

  double get lineTotal => quantity * unitPrice;
}
