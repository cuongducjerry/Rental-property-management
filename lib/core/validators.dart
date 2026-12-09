/// Cac ham kiem tra du lieu nhap cho Form (tra ve null neu hop le).
library;

class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final _phoneRegex = RegExp(r'^0\d{9}$');

  static String? required(String? value, {String field = 'Trường này'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field không được để trống';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập email';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Email không hợp lệ';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
    if (value.length < 6) return 'Mật khẩu tối thiểu 6 ký tự';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Vui lòng nhập lại mật khẩu';
    if (value != original) return 'Mật khẩu nhập lại không khớp';
    return null;
  }

  /// So dien thoai Viet Nam: 10 so, bat dau bang 0.
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập số điện thoại';
    }
    if (!_phoneRegex.hasMatch(value.trim())) {
      return 'Số điện thoại gồm 10 số, bắt đầu bằng 0';
    }
    return null;
  }

  /// So nguyen khong am (chi so dien nuoc, gia tien).
  static String? nonNegativeInt(String? value, {String field = 'Giá trị'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field không được để trống';
    }
    final n = int.tryParse(value.trim());
    if (n == null) return '$field phải là số nguyên';
    if (n < 0) return '$field không được âm';
    return null;
  }

  /// So nguyen duong (gia phong phai > 0).
  static String? positiveInt(String? value, {String field = 'Giá trị'}) {
    final base = nonNegativeInt(value, field: field);
    if (base != null) return base;
    if (int.parse(value!.trim()) == 0) return '$field phải lớn hơn 0';
    return null;
  }

  /// So thuc duong (dien tich).
  static String? positiveDouble(String? value, {String field = 'Giá trị'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field không được để trống';
    }
    final n = double.tryParse(value.trim().replaceAll(',', '.'));
    if (n == null) return '$field phải là số';
    if (n <= 0) return '$field phải lớn hơn 0';
    return null;
  }

  /// Chi so moi phai >= chi so cu.
  static String? meterReading(String? value, int oldReading) {
    final base = nonNegativeInt(value, field: 'Chỉ số');
    if (base != null) return base;
    if (int.parse(value!.trim()) < oldReading) {
      return 'Chỉ số mới phải ≥ chỉ số cũ ($oldReading)';
    }
    return null;
  }

  /// Ma moi vao phong: 6 ky tu chu/so.
  static String? inviteCode(String? value) {
    if (value == null || value.trim().isEmpty) return 'Vui lòng nhập mã phòng';
    if (!RegExp(r'^[A-Za-z0-9]{6}$').hasMatch(value.trim())) {
      return 'Mã phòng gồm 6 ký tự chữ và số';
    }
    return null;
  }
}
