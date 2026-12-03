import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

class FakeFirebaseAuth implements FirebaseAuth {
  FakeFirebaseAuth({User? initialUser}) : _user = initialUser;

  final StreamController<User?> _changes =
      StreamController<User?>.broadcast(sync: true);

  User? _user;

  FirebaseAuthException? signInError;
  FirebaseAuthException? signUpError;
  FirebaseAuthException? signOutError;

  int signInCalls = 0;
  int signUpCalls = 0;
  String? lastEmail;
  String? lastPassword;

  @override
  Stream<User?> authStateChanges() async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    lastEmail = email;
    lastPassword = password;

    if (signInError case final FirebaseAuthException error) {
      throw error;
    }

    _user = FakeAuthUser(email);
    _changes.add(_user);
    return FakeUserCredential();
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signUpCalls++;
    lastEmail = email;
    lastPassword = password;

    if (signUpError case final FirebaseAuthException error) {
      throw error;
    }

    _user = FakeAuthUser(email);
    _changes.add(_user);
    return FakeUserCredential();
  }

  @override
  Future<void> signOut() async {
    if (signOutError case final FirebaseAuthException error) {
      throw error;
    }

    _user = null;
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthUser implements User {
  FakeAuthUser(this.email);

  @override
  final String? email;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeUserCredential implements UserCredential {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFirebaseAuthException extends FirebaseAuthException {
  FakeFirebaseAuthException({required super.code, super.message});
}
