import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../models/app_user.dart';

/// Loi xac thuc da duoc dich sang tieng Viet de hien thi cho nguoi dung.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

/// Giao dien (interface) dich vu xac thuc.
///
/// Tach thanh abstract class de:
///  - AuthProvider khong phu thuoc truc tiep vao Firebase.
///  - Widget Test co the dung FakeAuthService ma khong can khoi tao Firebase.
abstract class AuthService {
  /// Phat ra uid khi dang nhap, null khi dang xuat.
  Stream<String?> authStateChanges();

  /// Theo doi ho so nguoi dung theo thoi gian thuc.
  Stream<AppUser?> profileStream(String uid);

  Future<void> signIn({required String email, required String password});

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> updateProfile(String uid, Map<String, dynamic> data);

  Future<void> signOut();
}

/// Cai dat AuthService bang Firebase Authentication + Cloud Firestore.
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(Collections.users);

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
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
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
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final user = AppUser(
        uid: uid,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: role,
        houseName: role == UserRole.landlord ? 'Nhà trọ của ${name.trim()}' : '',
        createdAt: DateTime.now(),
      );
      // Tao ho so nguoi dung trong Firestore ngay sau khi tao tai khoan (timeout 10s).
      await _users.doc(uid).set(user.toMap()).timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw AuthException(
              'Chưa bật Firestore Database trên Firebase Console. Vui lòng bật Firestore theo hướng dẫn.',
            ),
          );
      await cred.user!.updateDisplayName(name.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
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
  Future<void> updateProfile(String uid, Map<String, dynamic> data) =>
      _users.doc(uid).update(data);

  @override
  Future<void> signOut() => _auth.signOut();

  /// Chuyen ma loi Firebase sang thong bao tieng Viet.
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
        return 'Mật khẩu quá yếu (tối thiểu 6 ký tự).';
      case 'too-many-requests':
        return 'Bạn thử quá nhiều lần, vui lòng đợi một lát.';
      case 'network-request-failed':
        return 'Không có kết nối mạng.';
      default:
        return 'Đã xảy ra lỗi ($code).';
    }
  }
}
