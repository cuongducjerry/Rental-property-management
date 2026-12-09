import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/firestore_service.dart';

/// Lop co so cho cac Provider du lieu (phong, hoa don, su co, thong bao).
///
/// Duoc gan voi nguoi dung hien tai qua `ChangeNotifierProxyProvider`:
/// moi khi AuthProvider thay doi, [bindUser] duoc goi. Neu nguoi dung
/// (hoac vai tro / phong cua ho) thay doi thi huy cac stream cu va
/// lang nghe lai du lieu moi.
abstract class BaseDataProvider extends ChangeNotifier {
  final FirestoreService service;

  BaseDataProvider(this.service);

  final List<StreamSubscription<dynamic>> _subs = [];
  String? _bindingKey;
  bool _disposed = false;

  bool _loading = false;
  String? _error;

  AppUser? currentUser;

  bool get isLoading => _loading;
  String? get error => _error;

  /// Goi tu ProxyProvider.update (dang trong qua trinh build) nen KHONG
  /// duoc goi notifyListeners dong bo - chi lap lich bang microtask.
  void bindUser(AppUser? user) {
    final key = user == null
        ? null
        : '${user.uid}|${user.role}|${user.roomId}|${user.landlordId}';
    currentUser = user;
    if (key == _bindingKey) return;
    _bindingKey = key;

    cancelSubscriptions();
    resetData();
    _error = null;
    if (user != null) subscribe(user);
    // Chi hien trang thai "dang tai" khi thuc su co stream dang cho du lieu.
    _loading = _subs.isNotEmpty;
    scheduleMicrotask(safeNotify);
  }

  /// Lop con dang ky cac stream can thiet cho [user].
  @protected
  void subscribe(AppUser user);

  /// Lop con xoa du lieu cu (khi dang xuat / doi nguoi dung).
  @protected
  void resetData();

  /// Lang nghe mot stream va tu dong quan ly huy dang ky.
  @protected
  void listenTo<T>(Stream<T> stream, void Function(T data) onData) {
    _subs.add(stream.listen(
      (data) {
        _loading = false;
        onData(data);
        safeNotify();
      },
      onError: (Object e) {
        _loading = false;
        _error = 'Lỗi tải dữ liệu: $e';
        safeNotify();
      },
    ));
  }

  @protected
  void cancelSubscriptions() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }

  /// Thuc thi thao tac ghi du lieu; tra ve null neu thanh cong,
  /// nguoc lai tra ve thong bao loi de hien SnackBar.
  @protected
  Future<String?> guard(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } on ArgumentError catch (e) {
      return '${e.message}';
    } catch (e) {
      return 'Đã xảy ra lỗi: $e';
    }
  }

  @protected
  void safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cancelSubscriptions();
    super.dispose();
  }
}
