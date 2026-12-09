import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tro/core/formatters.dart';
import 'package:smart_tro/core/validators.dart';
import 'package:smart_tro/services/invite_code.dart';

void main() {
  group('Validators', () {
    test('email hop le / khong hop le', () {
      expect(Validators.email('chutro@gmail.com'), isNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('abc@'), isNotNull);
      expect(Validators.email('abc.gmail.com'), isNotNull);
    });

    test('mat khau toi thieu 6 ky tu', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('so dien thoai Viet Nam 10 so bat dau bang 0', () {
      expect(Validators.phone('0912345678'), isNull);
      expect(Validators.phone('912345678'), isNotNull);
      expect(Validators.phone('09123abc78'), isNotNull);
    });

    test('chi so moi phai lon hon hoac bang chi so cu', () {
      expect(Validators.meterReading('120', 100), isNull);
      expect(Validators.meterReading('100', 100), isNull);
      expect(Validators.meterReading('99', 100), isNotNull);
      expect(Validators.meterReading('abc', 100), isNotNull);
    });

    test('nhap lai mat khau phai khop', () {
      expect(Validators.confirmPassword('abcdef', 'abcdef'), isNull);
      expect(Validators.confirmPassword('abcdeg', 'abcdef'), isNotNull);
    });

    test('ma phong gom 6 ky tu chu so', () {
      expect(Validators.inviteCode('AB12CD'), isNull);
      expect(Validators.inviteCode('AB12'), isNotNull);
      expect(Validators.inviteCode('AB-12C'), isNotNull);
    });
  });

  group('Formatters', () {
    test('dinh dang tien VND co dau cham hang nghin', () {
      expect(Formatters.vnd(0), '0 ₫');
      expect(Formatters.vnd(3500), '3.500 ₫');
      expect(Formatters.vnd(3835000), '3.835.000 ₫');
      expect(Formatters.vnd(-120000), '-120.000 ₫');
    });

    test('khoa ky hoa don va nhan hien thi', () {
      expect(Formatters.monthKey(DateTime(2026, 3, 15)), '2026-03');
      expect(Formatters.monthLabel('2026-03'), 'Tháng 03/2026');
      expect(Formatters.monthFromKey('2026-12'), DateTime(2026, 12));
    });

    test('dinh dang ngay dd/MM/yyyy', () {
      expect(Formatters.date(DateTime(2026, 1, 5)), '05/01/2026');
    });

    test('thoi gian tuong doi', () {
      final now = DateTime(2026, 12, 9, 12);
      expect(Formatters.relative(now.subtract(const Duration(seconds: 20)), now: now), 'Vừa xong');
      expect(Formatters.relative(now.subtract(const Duration(minutes: 5)), now: now), '5 phút trước');
      expect(Formatters.relative(now.subtract(const Duration(hours: 3)), now: now), '3 giờ trước');
    });
  });

  group('InviteCode', () {
    test('ma sinh ra co 6 ky tu thuoc bang chu cai cho phep', () {
      final code = InviteCode.generate(Random(42));
      expect(code.length, InviteCode.length);
      for (final ch in code.split('')) {
        expect(InviteCode.alphabet.contains(ch), isTrue);
      }
      // Ma hop le theo Validators.
      expect(Validators.inviteCode(code), isNull);
    });

    test('chuan hoa ma nguoi dung nhap', () {
      expect(InviteCode.normalize('  ab12cd '), 'AB12CD');
    });
  });
}
