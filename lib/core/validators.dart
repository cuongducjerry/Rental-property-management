import 'constants.dart';

class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final _phoneRegex = RegExp(r'^0\d{9}$');
  static final _cccdRegex = RegExp(r'^\d{12}$');
  static final _bankAccountRegex = RegExp(r'^[A-Za-z0-9]{6,20}$');
  static final _hasLetter = RegExp(r'[A-Za-z]');
  static final _hasDigit = RegExp(r'\d');

  static String normalizePhone(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s.-]'), '');
    if (cleaned.startsWith('+84') && cleaned.length == 12) {
      return '0${cleaned.substring(3)}';
    }
    if (cleaned.startsWith('84') && cleaned.length == 11) {
      return '0${cleaned.substring(2)}';
    }
    return cleaned;
  }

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
    if (value.length < ValidationBounds.minPasswordLength) {
      return 'Mật khẩu tối thiểu ${ValidationBounds.minPasswordLength} ký tự';
    }
    if (!_hasLetter.hasMatch(value) || !_hasDigit.hasMatch(value)) {
      return 'Mật khẩu cần có ít nhất 1 chữ cái và 1 chữ số';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Vui lòng nhập lại mật khẩu';
    if (value != original) return 'Mật khẩu nhập lại không khớp';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập số điện thoại';
    }
    final normalized = normalizePhone(value);
    if (!_phoneRegex.hasMatch(normalized)) {
      return 'Số điện thoại gồm 10 số (0xxx hoặc +84xxx)';
    }
    return null;
  }

  static String? cccd(String? value, {bool isRequired = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isRequired ? 'Vui lòng nhập số CCCD' : null;
    }
    if (!_cccdRegex.hasMatch(trimmed)) {
      return 'CCCD phải gồm đúng 12 chữ số';
    }
    return null;
  }

  static String? bankAccount(String? value, {bool isRequired = false}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isRequired ? 'Vui lòng nhập số tài khoản' : null;
    }
    if (!_bankAccountRegex.hasMatch(trimmed)) {
      return 'Số tài khoản gồm 6–20 ký tự chữ hoặc số';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {String field = 'Giá trị'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field không được để trống';
    }
    final n = int.tryParse(value.trim());
    if (n == null) return '$field phải là số nguyên';
    if (n < 0) return '$field không được âm';
    return null;
  }

  static String? intRange(
    String? value, {
    required int min,
    required int max,
    String field = 'Giá trị',
  }) {
    final base = nonNegativeInt(value, field: field);
    if (base != null) return base;
    final n = int.parse(value!.trim());
    if (n < min || n > max) {
      return '$field phải từ $min đến $max';
    }
    return null;
  }

  static String? positiveInt(String? value, {String field = 'Giá trị'}) {
    final base = nonNegativeInt(value, field: field);
    if (base != null) return base;
    if (int.parse(value!.trim()) == 0) return '$field phải lớn hơn 0';
    return null;
  }

  static String? positiveDouble(
    String? value, {
    String field = 'Giá trị',
    double? min,
    double? max,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$field không được để trống';
    }
    final n = double.tryParse(value.trim().replaceAll(',', '.'));
    if (n == null) return '$field phải là số';
    if (n <= 0) return '$field phải lớn hơn 0';
    if (min != null && n < min) return '$field tối thiểu $min';
    if (max != null && n > max) return '$field tối đa $max';
    return null;
  }

  static String? meterReading(String? value, int oldReading) {
    final base = nonNegativeInt(value, field: 'Chỉ số');
    if (base != null) return base;
    if (int.parse(value!.trim()) < oldReading) {
      return 'Chỉ số mới phải ≥ chỉ số cũ ($oldReading)';
    }
    return null;
  }

  static bool isAnomalousReading({
    required int electricOld,
    required int electricNew,
    required int waterOld,
    required int waterNew,
  }) {
    final eDiff = electricNew - electricOld;
    final wDiff = waterNew - waterOld;
    return eDiff > ValidationBounds.electricSpikeThreshold ||
        wDiff > ValidationBounds.waterSpikeThreshold;
  }

  static String? inviteCode(String? value) {
    if (value == null || value.trim().isEmpty) return 'Vui lòng nhập mã phòng';
    if (!RegExp(r'^[A-Za-z0-9]{6}$').hasMatch(value.trim())) {
      return 'Mã phòng gồm 6 ký tự chữ và số';
    }
    return null;
  }

  static String? houseName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Vui lòng nhập tên nhà trọ';
    if (trimmed.length < 3 || trimmed.length > 80) {
      return 'Tên nhà trọ phải từ 3–80 ký tự';
    }
    if (!RegExp(r'[A-Za-zÀ-ỹ]').hasMatch(trimmed)) {
      return 'Tên nhà trọ phải chứa chữ cái hợp lệ';
    }
    return null;
  }

  static String? address(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Vui lòng nhập địa chỉ nhà trọ';
    if (trimmed.length < 10 || trimmed.length > 200) {
      return 'Địa chỉ phải từ 10–200 ký tự (số nhà/đường, phường/xã, quận/tỉnh)';
    }
    if (!RegExp(r'[A-Za-zÀ-ỹ]').hasMatch(trimmed)) {
      return 'Địa chỉ không hợp lệ';
    }
    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length < 3) {
      return 'Địa chỉ quá ngắn, vui lòng nhập rõ đường/phường/quận';
    }
    if (RegExp(r'(.)\1{4,}').hasMatch(trimmed)) {
      return 'Địa chỉ chứa ký tự lặp bất thường';
    }
    return null;
  }

  static String? roomPrefix(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Vui lòng nhập tiền tố phòng';
    if (!RegExp(r'^[A-Za-z0-9_-]{1,6}$').hasMatch(trimmed)) {
      return 'Tiền tố gồm 1–6 ký tự chữ/số (VD: P, A, PH)';
    }
    return null;
  }
}
