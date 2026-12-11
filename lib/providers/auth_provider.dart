import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service;

  StreamSubscription<String?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  String? _uid;
  AppUser? _user;
  bool _initializing = true;
  bool _busy = false;
  String? _error;
  bool _disposed = false;

  AuthProvider(this._service) {
    _authSub = _service.authStateChanges().listen(
      _onAuthChanged,
      onError: (Object e) {
        _initializing = false;
        _error = '$e';
        _safeNotify();
      },
    );
  }

  bool get isInitializing => _initializing;
  bool get isBusy => _busy;
  bool get isLoggedIn => _uid != null;
  bool get isEmailVerified => _service.isEmailVerified;
  String? get uid => _uid;
  AppUser? get user => _user;
  String? get error => _error;

  void _onAuthChanged(String? uid) {
    _profileSub?.cancel();
    _uid = uid;
    if (uid == null) {
      _user = null;
      _initializing = false;
      _safeNotify();
      return;
    }
    _profileSub = _service.profileStream(uid).listen(
      (profile) {
        _user = profile;
        _initializing = false;
        _safeNotify();
      },
      onError: (Object e) {
        _error = 'Không tải được hồ sơ: $e';
        _initializing = false;
        _safeNotify();
      },
    );
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => _service.signIn(email: email, password: password));

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) =>
      _run(() => _service.register(
            name: name,
            email: email,
            phone: phone,
            password: password,
            role: role,
          ));

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _service.sendPasswordReset(email));

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _run(() => _service.changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          ));

  Future<bool> sendEmailVerification() =>
      _run(() => _service.sendEmailVerification());

  Future<bool> checkEmailVerified() async {
    final verified = await _service.reloadAndCheckEmailVerified();
    _safeNotify();
    return verified;
  }

  Future<bool> updateProfile(Map<String, dynamic> data) {
    final uid = _uid;
    if (uid == null) return Future.value(false);
    return _run(() => _service.updateProfile(uid, data));
  }

  Future<void> signOut() async {
    await _service.signOut();
  }

  void clearError() {
    _error = null;
    _safeNotify();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    _safeNotify();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Đã xảy ra lỗi: $e';
      return false;
    } finally {
      _busy = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
