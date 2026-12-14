import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'auth_repository.dart';

class FirebaseAuthRepository extends AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance {
    _subscription = _auth.userChanges().listen((_) {
      _ready = true;
      if (!_creatingAccount) notifyListeners();
    });
  }
  final FirebaseAuth _auth;
  late final StreamSubscription<User?> _subscription;
  bool _ready = false;
  bool _creatingAccount = false;
  @override
  bool get ready => _ready && !_creatingAccount;
  @override
  Account? get account {
    final user = _auth.currentUser;
    if (user == null) return null;
    return Account(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!
          : 'Користувач',
      photoUrl: user.photoURL,
    );
  }

  User get _user =>
      _auth.currentUser ??
      (throw const AuthFailure('Сеанс завершився. Увійдіть знову.'));

  Future<void> _run(Future<void> Function() operation) async {
    try {
      await operation();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error.code));
    }
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _creatingAccount = true;
    try {
      await _run(() async {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        try {
          await result.user!.updateDisplayName(name.trim());
        } catch (_) {
          // Account creation is committed by Firebase even if the following profile update fails.
          await _auth.signOut();
          throw const AuthFailure(
            'Акаунт створено, але ім’я не збережено. Увійдіть і оновіть профіль.',
          );
        }
      });
    } finally {
      _creatingAccount = false;
      _ready = true;
      notifyListeners();
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _run(() async {
        await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      });
  @override
  Future<void> signOut() => _run(_auth.signOut);
  @override
  Future<void> resetPassword(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));
  @override
  Future<void> updatePhoto(String url) => _run(() async {
    final user = _user;
    await user.updatePhotoURL(url);
    await user.reload();
    notifyListeners();
  });
  @override
  Future<void> updateProfile({required String name}) => _run(() async {
    final user = _user;
    await user.updateDisplayName(name.trim());
    await user.reload();
    notifyListeners();
  });
  Future<void> _reauthenticate(String password) async {
    final user = _user;
    final email = user.email;
    if (email == null) {
      throw const AuthFailure('Цей акаунт не має входу за email і паролем.');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
  }

  @override
  Future<void> requestEmailChange({
    required String email,
    required String currentPassword,
  }) => _run(() async {
    await _reauthenticate(currentPassword);
    await _user.verifyBeforeUpdateEmail(email.trim());
  });
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _run(() async {
    await _reauthenticate(currentPassword);
    await _user.updatePassword(newPassword);
  });
  @override
  Future<void> reload() => _run(() async {
    await _user.reload();
    notifyListeners();
  });
  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  static String _message(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-login-credentials' =>
      'Не вдалося підтвердити дані. Перевірте email і пароль.',
    'email-already-in-use' =>
      'Ця пошта вже використовується. Спробуйте увійти або відновити пароль.',
    'invalid-email' => 'Вкажіть коректну електронну пошту.',
    'weak-password' || 'password-does-not-meet-requirements' =>
      'Пароль не відповідає політиці проєкту. Використайте складніший пароль.',
    'network-request-failed' =>
      'Немає зв’язку. Перевірте інтернет і повторіть спробу.',
    'too-many-requests' => 'Забагато спроб. Спробуйте пізніше.',
    'requires-recent-login' => 'Потрібне повторне підтвердження входу. Вкажіть поточний пароль або увійдіть знову.',
    'user-disabled' => 'Цей обліковий запис вимкнено.',
    'user-token-expired' ||
    'invalid-user-token' => 'Сеанс завершився. Вийдіть і увійдіть знову.',
    'operation-not-allowed' =>
      'Цей спосіб входу ще не ввімкнено для застосунку.',
    _ => 'Не вдалося виконати дію. Повторіть спробу пізніше.',
  };
}
