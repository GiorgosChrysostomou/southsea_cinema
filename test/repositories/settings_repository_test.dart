import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/customer_settings.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';

void main() {
  group('SettingsRepository', () {
    test('loads empty settings for a user without a document', () async {
      final SettingsRepository repository = SettingsRepository(
        firestore: FakeFirebaseFirestore(),
      );

      final CustomerSettings settings =
          await repository.loadSettings('new-user');

      expect(settings.fullName, isEmpty);
      expect(settings.address, isEmpty);
      expect(settings.email, isEmpty);
      expect(settings.patronNumber, isEmpty);
      expect(settings.emailNews, isFalse);
      expect(settings.darkMode, isTrue);
    });

    test("saves and loads all settings for the user's document", () async {
      final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
      final SettingsRepository repository =
          SettingsRepository(firestore: firestore);
      const String uid = 'customer-123';
      const CustomerSettings expected = CustomerSettings(
        fullName: 'Sam Example',
        address: '12 Southsea Road',
        email: 'sam@example.com',
        patronNumber: 'SC-2048',
        emailNews: true,
        darkMode: false,
      );

      await repository.saveSettings(uid, expected);

      final Map<String, dynamic>? stored =
          (await firestore.collection('users').doc(uid).get()).data();
      final CustomerSettings loaded = await repository.loadSettings(uid);

      expect(stored, expected.toMap());
      expect(loaded.fullName, expected.fullName);
      expect(loaded.address, expected.address);
      expect(loaded.email, expected.email);
      expect(loaded.patronNumber, expected.patronNumber);
      expect(loaded.emailNews, isTrue);
      expect(loaded.darkMode, isFalse);
    });
  });
}
