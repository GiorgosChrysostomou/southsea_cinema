import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';

void main() {
  group('AuthRepository', () {
    test('signs up and exposes the new user', () async {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth();
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);

      final UserCredential result =
          await repository.signUp('sam@example.com', 'secure1');

      expect(result.user?.email, 'sam@example.com');
      expect(repository.currentUser?.email, 'sam@example.com');
    });

    test('signs in and publishes the signed-in user', () async {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
        mockUser: MockUser(email: 'sam@example.com'),
      );
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);
      final Future<User?> nextUser =
          repository.authStateChanges.where((User? user) => user != null).first;

      final UserCredential result =
          await repository.signIn('sam@example.com', 'secure1');

      expect(result.user?.email, 'sam@example.com');
      expect(repository.currentUser?.email, 'sam@example.com');
      expect((await nextUser)?.email, 'sam@example.com');
    });

    test('signs in with Google using the web popup', () async {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
        mockUser: MockUser(email: 'google@example.com'),
      );
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);

      final User? user = await repository.signInWithGoogle(isWeb: true);

      expect(user?.email, 'google@example.com');
      expect(repository.currentUser?.email, 'google@example.com');
    });

    test('uses the native Google provider outside the web', () async {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
        mockUser: MockUser(email: 'google@example.com'),
      );
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);

      final User? user = await repository.signInWithGoogle(isWeb: false);

      expect(user?.email, 'google@example.com');
      expect(repository.currentUser?.email, 'google@example.com');
    });

    test('signs out the current user', () async {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
        mockUser: MockUser(email: 'sam@example.com'),
        signedIn: true,
      );
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);
      expect(repository.currentUser?.email, 'sam@example.com');

      await repository.signOut();

      expect(repository.currentUser, isNull);
    });

    test('exposes current user when already signed in', () {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth(
        mockUser: MockUser(email: 'sam@example.com'),
        signedIn: true,
      );
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);

      expect(repository.currentUser?.email, 'sam@example.com');
    });

    test('propagates a failed sign-in', () async {
      final MockFirebaseAuth firebaseAuth = MockFirebaseAuth();
      whenCalling(
        Invocation.method(
          #signInWithEmailAndPassword,
          null,
          {
            #email: 'sam@example.com',
            #password: 'incorrect',
          },
        ),
      ).on(firebaseAuth).thenThrow(
            TestFirebaseAuthException(
              code: 'invalid-credential',
              message: 'Email or password is incorrect',
            ),
          );
      final AuthRepository repository =
          AuthRepository(firebaseAuth: firebaseAuth);

      await expectLater(
        () async => repository.signIn('sam@example.com', 'incorrect'),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(repository.currentUser, isNull);
    });
  });
}

class TestFirebaseAuthException extends FirebaseAuthException {
  TestFirebaseAuthException({required super.code, super.message});
}
