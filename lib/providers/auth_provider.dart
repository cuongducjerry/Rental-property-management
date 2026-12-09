import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

/// Quan ly trang thai dang nhap va ho so nguoi dung hien tai.
///
/// Luong hoat dong:
///   Firebase Auth (uid) -> lang nghe ho so Firestore -> [user] thay doi
///   -> AuthGate tu dong dieu huong sang man hinh phu hop voi vai tro.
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

  /// Dang kiem tra phien dang nhap luc mo app (hien Splash).
  bool get isInitializing => _initializing;

  /// Dang goi API (hien loading tren nut bam).
  bool get isBusy => _busy;

  bool get isLoggedIn => _uid != null;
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
    // Lang nghe ho so theo thoi gian thuc: khi nguoi thue duoc gan phong
    // hoac chu tro doi bang gia, giao dien cap nhat ngay.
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

  /// Cap nhat ho so (ten, sdt, bang gia, vi tri...) cua nguoi dung hien tai.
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

  /// Bao boc mot thao tac bat dong bo: bat/tat trang thai busy va bat loi.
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
