/// Cac ham dinh dang hien thi (tien te, ngay thang, ky hoa don).
///
/// Tu viet thay vi dung package `intl` de giam phu thuoc va de viet unit test.
library;

class Formatters {
  Formatters._();

  /// Dinh dang so tien VND: 3500000 -> "3.500.000 ₫".
  static String vnd(num amount) {
    final rounded = amount.round();
    final negative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      // Chen dau cham sau moi nhom 3 chu so (tinh tu ben phai).
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return '${negative ? '-' : ''}${buffer.toString()} ₫';
  }

  /// Dinh dang ngay: 2026-12-09 -> "09/12/2026".
  static String date(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year}';

  /// Dinh dang ngay gio: "09/12/2026 14:05".
  static String dateTime(DateTime d) =>
      '${date(d)} ${_two(d.hour)}:${_two(d.minute)}';

  /// Gio phut: "14:05".
  static String time(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  /// Khoa ky hoa don luu trong DB: DateTime(2026, 12) -> "2026-12".
  /// Dang yyyy-MM giup sap xep theo chuoi dung thu tu thoi gian.
  static String monthKey(DateTime d) => '${d.year}-${_two(d.month)}';

  /// Hien thi ky hoa don: "2026-12" -> "Tháng 12/2026".
  static String monthLabel(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return key;
    return 'Tháng ${parts[1]}/${parts[0]}';
  }

  /// Chuyen khoa ky "2026-12" ve DateTime ngay dau thang.
  static DateTime monthFromKey(String key) {
    final parts = key.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  /// Thoi gian tuong doi ngan gon cho danh sach thong bao.
  static String relative(DateTime d, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inHours < 1) return '${diff.inMinutes} phút trước';
    if (diff.inDays < 1) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return date(d);
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
