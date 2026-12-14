import 'package:flutter/foundation.dart';

class Account {
  const Account({
    required this.uid,
    required this.email,
    required this.name,
    this.photoUrl,
  });
  final String uid, email, name;
  final String? photoUrl;
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class AuthRepository extends ChangeNotifier {
  bool get ready;
  Account? get account;
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signIn({required String email, required String password});
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> updatePhoto(String url) async => throw UnsupportedError("photo");
  Future<void> updateProfile({required String name});
  Future<void> requestEmailChange({
    required String email,
    required String currentPassword,
  });
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> reload();
}
