class BookingItem {
  final String movieTitle;
  final int quantity;
  final double unitPrice;

  const BookingItem({
    required this.movieTitle,
    required this.quantity,
    required this.unitPrice,
  });

  factory BookingItem.fromMap(Map<String, dynamic> map) {
    return BookingItem(
      movieTitle: map['movieTitle'] as String,
      quantity: (map['quantity'] as num).toInt(),
      unitPrice: (map['unitPrice'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieTitle': movieTitle,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'lineTotal': lineTotal,
    };
  }

  double get lineTotal => quantity * unitPrice;
}
