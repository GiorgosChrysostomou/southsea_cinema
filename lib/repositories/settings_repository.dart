import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:southsea_cinema/models/customer_settings.dart';

class SettingsRepository {
  final FirebaseFirestore _firestore;

  SettingsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<CustomerSettings> loadSettings(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> document =
        await _firestore.collection('users').doc(uid).get();
    final Map<String, dynamic>? data = document.data();

    if (!document.exists || data == null) {
      return const CustomerSettings();
    }

    return CustomerSettings.fromMap(data);
  }

  Future<void> saveSettings(String uid, CustomerSettings settings) {
    return _firestore
        .collection('users')
        .doc(uid)
        .set(settings.toMap());
  }
}
