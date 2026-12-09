import 'dart:math';

/// Sinh ma moi vao phong gom 6 ky tu.
///
/// Bo cac ky tu de nham lan (0/O, 1/I/L) de nguoi thue nhap de dang.
class InviteCode {
  InviteCode._();

  static const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const length = 6;

  /// [random] co the truyen vao (vd. Random(42)) de test cho ket qua co dinh.
  static String generate([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(length, (_) => alphabet[r.nextInt(alphabet.length)])
        .join();
  }

  /// Chuan hoa ma nguoi dung nhap: bo khoang trang, viet hoa.
  static String normalize(String input) => input.trim().toUpperCase();
}
