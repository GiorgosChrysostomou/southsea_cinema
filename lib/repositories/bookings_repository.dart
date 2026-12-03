import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:southsea_cinema/models/booking.dart';

class BookingsRepository {
  final FirebaseFirestore _firestore;

  BookingsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Booking> saveBooking(String uid, Booking booking) async {
    final DocumentReference<Map<String, dynamic>> userReference =
        _firestore.collection('users').doc(uid);
    final DocumentReference<Map<String, dynamic>> counterReference =
        userReference.collection('bookingCounters').doc('bookings');
    final DocumentReference<Map<String, dynamic>> bookingReference =
        userReference.collection('bookings').doc();

    final int bookingNumber = await _firestore.runTransaction<int>(
      (Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> counterSnapshot =
            await transaction.get(counterReference);
        final num? lastBookingNumber =
            counterSnapshot.data()?['lastBookingNumber'] as num?;
        final int nextBookingNumber = (lastBookingNumber?.toInt() ?? 1000) + 1;
        final Booking savedBooking = booking.copyWith(
          id: bookingReference.id,
          bookingNumber: nextBookingNumber,
        );

        transaction.set(
          counterReference,
          {'lastBookingNumber': nextBookingNumber},
        );
        transaction.set(bookingReference, savedBooking.toMap());
        return nextBookingNumber;
      },
    );

    return booking.copyWith(
      id: bookingReference.id,
      bookingNumber: bookingNumber,
    );
  }

  Future<List<Booking>> getBookings(String uid) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .collection('bookings')
        .orderBy('date', descending: true)
        .get();

    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> document) {
      return Booking.fromMap(document.data(), id: document.id);
    }).toList();
  }
}
