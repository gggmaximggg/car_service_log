import 'dart:async';

import 'package:car_service_log/core/auth/auth_repository.dart';
import 'package:car_service_log/core/auth/firebase_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _User extends Fake implements User {
  @override
  final String uid = 'test-user';
  @override
  final String email = 'user@example.com';
  @override
  String? displayName;
  @override
  String? photoURL;
  Completer<void>? profileUpdate;
  bool failProfile = false;
  bool failReauthentication = false;
  final calls = <String>[];

  @override
  Future<void> updateDisplayName(String? value) async {
    if (profileUpdate != null) await profileUpdate!.future;
    if (failProfile) {
      throw FirebaseAuthException(code: 'network-request-failed');
    }
    displayName = value;
  }

  @override
  Future<void> updatePhotoURL(String? value) async => photoURL = value;

  @override
  Future<void> reload() async {}

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    calls.add('reauthenticate');
    if (failReauthentication) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return _Credential(this);
  }

  @override
  Future<void> updatePassword(String password) async => calls.add('password');

  @override
  Future<void> verifyBeforeUpdateEmail(
    String email, [
    ActionCodeSettings? settings,
  ]) async {
    calls.add('email:$email');
  }
}

class _Credential extends Fake implements UserCredential {
  _Credential(this.user);
  @override
  final User user;
}

class _Auth extends Fake implements FirebaseAuth {
  final changes = StreamController<User?>.broadcast(sync: true);
  final user = _User();
  @override
  User? currentUser;
  String? suppliedEmail, suppliedPassword, resetEmail;
  FirebaseAuthException? failure;
  int signOutCalls = 0;

  @override
  Stream<User?> userChanges() => changes.stream;

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) => signInWithEmailAndPassword(email: email, password: password);

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    suppliedEmail = email;
    suppliedPassword = password;
    if (failure != null) throw failure!;
    currentUser = user;
    changes.add(user);
    return _Credential(user);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    currentUser = null;
    changes.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    resetEmail = email;
  }
}

void main() {
  late _Auth auth;
  late FirebaseAuthRepository repository;

  setUp(() {
    auth = _Auth();
    repository = FirebaseAuthRepository(auth: auth);
  });
  tearDown(() async {
    repository.dispose();
    await auth.changes.close();
  });

  test('Restoration is pending until Firebase publishes the initial user', () {
    expect(repository.ready, isFalse);
    auth.changes.add(null);
    expect(repository.ready, isTrue);
    expect(repository.account, isNull);
  });

  test(
    'Sign-in trims email and preserves every character of the password',
    () async {
      await repository.signIn(
        email: ' user@example.com ',
        password: '  secret123  ',
      );
      expect(auth.suppliedEmail, 'user@example.com');
      expect(auth.suppliedPassword, '  secret123  ');
      expect(repository.account?.uid, auth.user.uid);
      await repository.resetPassword(' reset@example.com ');
      expect(auth.resetEmail, 'reset@example.com');
    },
  );

  test(
    'Registration does not publish a partially initialized account',
    () async {
      auth.user.profileUpdate = Completer<void>();
      final published = <Account?>[];
      repository.addListener(() => published.add(repository.account));
      final request = repository.signUp(
        name: ' Максим ',
        email: ' user@example.com ',
        password: 'secret123',
      );
      await Future<void>.delayed(Duration.zero);
      expect(repository.ready, isFalse);
      expect(published, isEmpty);
      auth.user.profileUpdate!.complete();
      await request;
      expect(repository.ready, isTrue);
      expect(published.single?.name, 'Максим');
    },
  );

  test(
    'A failed name update signs out without deleting the created account',
    () async {
      auth.user.failProfile = true;
      await expectLater(
        repository.signUp(
          name: 'Максим',
          email: 'user@example.com',
          password: 'secret123',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.message,
            'message',
            contains('Акаунт створено'),
          ),
        ),
      );
      expect(auth.signOutCalls, 1);
      expect(repository.ready, isTrue);
      expect(repository.account, isNull);
    },
  );

  test(
    'Password and email changes require successful reauthentication first',
    () async {
      auth.currentUser = auth.user;
      await repository.changePassword(
        currentPassword: 'old-secret',
        newPassword: 'new-secret',
      );
      await repository.requestEmailChange(
        email: ' new@example.com ',
        currentPassword: 'new-secret',
      );
      expect(auth.user.calls, [
        'reauthenticate',
        'password',
        'reauthenticate',
        'email:new@example.com',
      ]);
      auth.user.calls.clear();
      auth.user.failReauthentication = true;
      await expectLater(
        repository.changePassword(
          currentPassword: 'wrong',
          newPassword: 'unused',
        ),
        throwsA(isA<AuthFailure>()),
      );
      expect(auth.user.calls, ['reauthenticate']);
    },
  );

  test('Firebase errors are translated into a user-facing message', () async {
    auth.failure = FirebaseAuthException(code: 'network-request-failed');
    await expectLater(
      repository.signIn(email: 'user@example.com', password: 'secret123'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.message,
          'message',
          contains('Перевірте інтернет'),
        ),
      ),
    );
    expect(repository.account, isNull);
  });
}
