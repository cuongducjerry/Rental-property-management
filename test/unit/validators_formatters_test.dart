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

    test('mat khau manh toi thieu 8 ky tu gom chu va so', () {
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('abcdefgh'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('SmartTro1'), isNull);
    });

    test('so dien thoai Viet Nam ho tro 0xxx va +84xxx', () {
      expect(Validators.phone('0912345678'), isNull);
      expect(Validators.phone('+84912345678'), isNull);
      expect(Validators.phone('0912 345 678'), isNull);
      expect(Validators.phone('912345678'), isNotNull);
      expect(Validators.phone('09123abc78'), isNotNull);
      expect(Validators.normalizePhone('+84 912-345-678'), '0912345678');
    });

    test('cccd 12 chu so', () {
      expect(Validators.cccd('001201012345'), isNull);
      expect(Validators.cccd('12345'), isNotNull);
      expect(Validators.cccd('00120101234a'), isNotNull);
      expect(Validators.cccd('', isRequired: false), isNull);
    });

    test('so tai khoan ngan hang', () {
      expect(Validators.bankAccount('0123456789', isRequired: true), isNull);
      expect(Validators.bankAccount('123', isRequired: true), isNotNull);
      expect(Validators.bankAccount('', isRequired: true), isNotNull);
      expect(Validators.bankAccount('', isRequired: false), isNull);
    });

    test('intRange va positiveDouble theo bien do', () {
      expect(Validators.intRange('5', min: 1, max: 28), isNull);
      expect(Validators.intRange('0', min: 1, max: 28), isNotNull);
      expect(Validators.intRange('29', min: 1, max: 28), isNotNull);
      expect(Validators.positiveDouble('25.5', min: 5, max: 500), isNull);
      expect(Validators.positiveDouble('3', min: 5, max: 500), isNotNull);
    });

    test('chi so moi phai lon hon hoac bang chi so cu va phat hien dot bien', () {
      expect(Validators.meterReading('120', 100), isNull);
      expect(Validators.meterReading('100', 100), isNull);
      expect(Validators.meterReading('99', 100), isNotNull);
      expect(Validators.meterReading('abc', 100), isNotNull);
      expect(
        Validators.isAnomalousReading(
          electricOld: 100,
          electricNew: 1200,
          waterOld: 10,
          waterNew: 15,
        ),
        isTrue,
      );
      expect(
        Validators.isAnomalousReading(
          electricOld: 100,
          electricNew: 250,
          waterOld: 10,
          waterNew: 20,
        ),
        isFalse,
      );
    });

    test('nhap lai mat khau phai khop', () {
      expect(Validators.confirmPassword('abcdef12', 'abcdef12'), isNull);
      expect(Validators.confirmPassword('abcdeg12', 'abcdef12'), isNotNull);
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
      expect(Validators.inviteCode(code), isNull);
    });

    test('chuan hoa ma nguoi dung nhap', () {
      expect(InviteCode.normalize('  ab12cd '), 'AB12CD');
    });
  });
}
