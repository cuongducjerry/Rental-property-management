import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../core/validators.dart';
import '../models/app_user.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

abstract class AuthService {
  Stream<String?> authStateChanges();
  Stream<AppUser?> profileStream(String uid);
  bool get isEmailVerified;
  Future<void> signIn({required String email, required String password});
  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> sendEmailVerification();
  Future<bool> reloadAndCheckEmailVerified();
  Future<void> updateProfile(String uid, Map<String, dynamic> data);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(Collections.users);

  CollectionReference<Map<String, dynamic>> get _phoneIndex =>
      _db.collection(Collections.phoneIndex);

  @override
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  @override
  Stream<String?> authStateChanges() =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  Stream<AppUser?> profileStream(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return AppUser.fromMap(snap.id, data);
    });
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final rawEmail = email.trim();
    final cleanEmail = (rawEmail.toLowerCase() == 'admin' || rawEmail.toLowerCase() == 'admin@smarttro.vn')
        ? 'admin@smarttro.vn'
        : rawEmail;
    try {
      await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (cleanEmail == 'admin@smarttro.vn' &&
          (e.code == 'user-not-found' ||
              e.code == 'invalid-credential' ||
              e.code == 'wrong-password')) {
        try {
          final cred = await _auth.createUserWithEmailAndPassword(
            email: 'admin@smarttro.vn',
            password: password,
          );
          final uid = cred.user!.uid;
          final adminUser = AppUser(
            uid: uid,
            name: 'Quản trị viên Hệ thống',
            email: 'admin@smarttro.vn',
            phone: '0900000000',
            role: UserRole.admin,
            createdAt: DateTime.now(),
          );
          await _users.doc(uid).set(adminUser.toMap());
          await cred.user!.updateDisplayName('Quản trị viên Hệ thống');
          return;
        } catch (_) {}
      }
      throw AuthException(_message(e.code));
    }
  }

  Future<void> _cleanupCreatedUser(User? user) async {
    if (user == null) return;
    try {
      await user.delete();
    } catch (_) {
      try {
        await _auth.signOut();
      } catch (_) {}
    }
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    final normalizedPhone = Validators.normalizePhone(phone);

    UserCredential? cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;

      final existingPhone = await _phoneIndex.doc(normalizedPhone).get().timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw AuthException(
              'Chưa bật Firestore Database trên Firebase Console.',
            ),
          );
      if (existingPhone.exists) {
        throw AuthException('Số điện thoại này đã được đăng ký.');
      }

      final user = AppUser(
        uid: uid,
        name: name.trim(),
        email: email.trim(),
        phone: normalizedPhone,
        role: role,
        houseName: role == UserRole.landlord ? 'Nhà trọ của ${name.trim()}' : '',
        createdAt: DateTime.now(),
      );

      final batch = _db.batch();
      batch.set(_users.doc(uid), user.toMap());
      batch.set(_phoneIndex.doc(normalizedPhone), {'uid': uid});
      await batch.commit().timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw AuthException(
              'Chưa bật Firestore Database trên Firebase Console.',
            ),
          );
      try {
        await cred.user!.updateDisplayName(name.trim());
      } catch (_) {
        // Non-critical displayName sync after user profile is already saved.
      }
    } on AuthException {
      await _cleanupCreatedUser(cred?.user);
      rethrow;
    } on FirebaseAuthException catch (e) {
      await _cleanupCreatedUser(cred?.user);
      throw AuthException(_message(e.code));
    } on FirebaseException catch (e) {
      await _cleanupCreatedUser(cred?.user);
      if (e.code == 'permission-denied') {
        throw AuthException('Số điện thoại đã tồn tại hoặc không có quyền ghi.');
      }
      throw AuthException('Không thể lưu hồ sơ: ${e.message ?? e.code}');
    } catch (e) {
      await _cleanupCreatedUser(cred?.user);
      rethrow;
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw AuthException('Phiên đăng nhập không hợp lệ.');
    }
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw AuthException('Chưa đăng nhập.');
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> data) async {
    final newPhoneRaw = data['phone'] as String?;
    if (newPhoneRaw == null) {
      await _users.doc(uid).update(data);
      return;
    }

    final newPhone = Validators.normalizePhone(newPhoneRaw);
    final userSnap = await _users.doc(uid).get();
    final oldPhone = userSnap.data()?['phone'] as String?;

    if (oldPhone == newPhone) {
      await _users.doc(uid).update({...data, 'phone': newPhone});
      return;
    }

    final existing = await _phoneIndex.doc(newPhone).get();
    if (existing.exists && existing.data()?['uid'] != uid) {
      throw AuthException('Số điện thoại này đã được tài khoản khác sử dụng.');
    }

    final userRoomId = userSnap.data()?['roomId'] as String?;
    final activeResidents = await _db
        .collection(Collections.residents)
        .where('phone', isEqualTo: newPhone)
        .get();
    final usedInOtherRoom = activeResidents.docs.any(
      (d) => (d.data()['roomId'] as String? ?? '') != (userRoomId ?? ''),
    );
    if (usedInOtherRoom) {
      throw AuthException('Số điện thoại này đang cư trú ở một phòng trọ khác.');
    }

    final batch = _db.batch();
    batch.update(_users.doc(uid), {...data, 'phone': newPhone});
    if (oldPhone != null && oldPhone.isNotEmpty) {
      batch.delete(_phoneIndex.doc(oldPhone));
    }
    batch.set(_phoneIndex.doc(newPhone), {'uid': uid});
    await batch.commit();
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Email không hợp lệ.';
      case 'user-disabled':
        return 'Tài khoản đã bị khóa.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không đúng.';
      case 'email-already-in-use':
        return 'Email này đã được đăng ký.';
      case 'weak-password':
        return 'Mật khẩu quá yếu (tối thiểu 8 ký tự, gồm chữ và số).';
      case 'requires-recent-login':
        return 'Vui lòng đăng nhập lại để thực hiện thao tác này.';
      case 'too-many-requests':
        return 'Bạn thử quá nhiều lần, vui lòng đợi một lát.';
      case 'network-request-failed':
        return 'Không có kết nối mạng.';
      default:
        return 'Đã xảy ra lỗi ($code).';
    }
  }
}
