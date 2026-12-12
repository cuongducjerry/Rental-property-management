import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_tro/services/sepay_service.dart';
import 'package:smart_tro/services/vietqr_service.dart';

void main() {
  group('VietQrService.buildTransferContent', () {
    test('them tien to SEVQR khi requireSepayPrefix = true va bo dau gach thang', () {
      final content = VietQrService.buildTransferContent(
        roomName: 'P101',
        month: '2026-12',
        requireSepayPrefix: true,
      );
      expect(content, 'SEVQR P101 202612');
    });

    test('them ma dinh danh rieng theo createdAt de tranh trung hoa don cu', () {
      final t1 = DateTime.utc(2026, 12, 12, 4, 10, 0);
      final t2 = DateTime.utc(2026, 12, 12, 4, 10, 5);
      final c1 = VietQrService.buildTransferContent(
        roomName: 'P101',
        month: '2026-12',
        requireSepayPrefix: true,
        createdAt: t1,
      );
      final c2 = VietQrService.buildTransferContent(
        roomName: 'P101',
        month: '2026-12',
        requireSepayPrefix: true,
        createdAt: t2,
      );
      expect(c1, startsWith('SEVQR P101 202612 '));
      expect(c1, isNot(equals(c2)));
    });

    test('khong them SEVQR khi requireSepayPrefix = false', () {
      final content = VietQrService.buildTransferContent(
        roomName: 'Phòng 101',
        month: '2026-12',
      );
      expect(content, 'Phong 101 202612');
    });
  });

  group('SepayService.parseAmount & parseVietnamDateUtc', () {
    test('parse amount_in dang String co thap phan va num', () {
      expect(SepayService.parseAmount('105000.00'), 105000.0);
      expect(SepayService.parseAmount('1,250,000.50'), 1250000.5);
      expect(SepayService.parseAmount(105000), 105000.0);
      expect(SepayService.parseAmount(null), 0.0);
      expect(SepayService.parseAmount('invalid'), 0.0);
    });

    test('parse transaction_date gio Viet Nam (UTC+7) ve UTC chuan', () {
      final utc = SepayService.parseVietnamDateUtc('2026-12-12 11:15:00');
      expect(utc, DateTime.utc(2026, 12, 12, 4, 15, 0));
    });
  });

  group('SepayService.matchesTransaction', () {
    test('khop giao dich VietinBank co tien to SEVQR va text ngan hang boc ngoai', () {
      final createdAt = DateTime.utc(2026, 12, 12, 4, 10, 0);
      final tag = VietQrService.invoiceTag(createdAt);
      final tx = {
        'id': '123',
        'amount_in': '105000.00',
        'amount_out': '0.00',
        'transaction_date': '2026-12-12 11:12:00',
        'transaction_content': 'CT nhanh 247 den: SEVQR P101 2026 12 $tag - FT261211',
      };
      expect(
        SepayService.matchesTransaction(
          tx,
          expectedAmount: 105000,
          transferContent: 'SEVQR P101 202612 $tag',
          createdAfter: createdAt,
        ),
        isTrue,
      );
    });

    test('khong khop giao dich cu truoc thoi diem lap hoa don hoac da dung roi', () {
      final createdAt = DateTime.utc(2026, 12, 12, 4, 10, 0); // 11:10 VN
      final oldTx = {
        'id': '100',
        'amount_in': '105000.00',
        'transaction_date': '2026-12-11 21:00:00', // hom qua
        'transaction_content': 'SEVQR P101 202612',
      };
      expect(
        SepayService.matchesTransaction(
          oldTx,
          expectedAmount: 105000,
          transferContent: 'SEVQR P101 202612',
          createdAfter: createdAt,
        ),
        isFalse,
      );

      final reusedTx = {
        'id': '101',
        'amount_in': '105000.00',
        'transaction_date': '2026-12-12 11:11:00',
        'transaction_content': 'SEVQR P101 202612',
      };
      expect(
        SepayService.matchesTransaction(
          reusedTx,
          expectedAmount: 105000,
          transferContent: 'SEVQR P101 202612',
          createdAfter: createdAt,
          excludedTransactionIds: const {'101'},
        ),
        isFalse,
      );
    });

    test('khong khop khi noi dung rong, thieu tien, hoac nham phong', () {
      expect(
        SepayService.matchesTransaction(
          {'amount_in': '105000.00', 'transaction_content': ''},
          expectedAmount: 105000,
          transferContent: 'SEVQR P101 202612',
        ),
        isFalse,
      );
      expect(
        SepayService.matchesTransaction(
          {'amount_in': '100000.00', 'transaction_content': 'SEVQR P101 202612'},
          expectedAmount: 105000,
          transferContent: 'SEVQR P101 202612',
        ),
        isFalse,
      );
      expect(
        SepayService.matchesTransaction(
          {'amount_in': '105000.00', 'transaction_content': 'SEVQR P102 202612'},
          expectedAmount: 105000,
          transferContent: 'SEVQR P101 202612',
        ),
        isFalse,
      );
    });
  });

  group('SepayService.checkPayment', () {
    test('goi dung endpoint my.sepay.vn voi account_number, transaction_date_min va tra ve transactionId', () async {
      Uri? capturedUri;
      String? capturedAuth;
      final createdAt = DateTime.utc(2026, 12, 12, 4, 10, 0);
      final expectedContent = VietQrService.buildTransferContent(
        roomName: 'P101',
        month: '2026-12',
        requireSepayPrefix: true,
        createdAt: createdAt,
      );
      final client = MockClient((request) async {
        capturedUri = request.url;
        capturedAuth = request.headers['Authorization'];
        return http.Response(
          jsonEncode({
            'status': 200,
            'transactions': [
              {
                'id': '999',
                'account_number': '101350378888',
                'amount_in': '105000.00',
                'amount_out': '0.00',
                'transaction_date': '2026-12-12 11:12:00',
                'transaction_content': expectedContent,
              },
            ],
          }),
          200,
        );
      });

      final result = await SepayService.checkPayment(
        sepayToken: 'test-token',
        accountNumber: '101350378888',
        expectedAmount: 105000,
        transferContent: expectedContent,
        createdAfter: createdAt,
        client: client,
      );

      expect(result.paid, isTrue);
      expect(result.transactionId, '999');
      expect(capturedUri?.host, 'my.sepay.vn');
      expect(capturedUri?.path, '/userapi/transactions/list');
      expect(capturedUri?.queryParameters['account_number'], '101350378888');
      expect(capturedUri?.queryParameters['transaction_date_min'], '2026-12-11');
      expect(capturedAuth, 'Bearer test-token');
    });

    test('tra ve thong bao loi ro rang khi token sai (401)', () async {
      final client = MockClient(
        (_) async => http.Response('{"status":401,"error":"Unauthorized"}', 401),
      );

      final result = await SepayService.checkPayment(
        sepayToken: 'bad-token',
        accountNumber: '101350378888',
        expectedAmount: 105000,
        transferContent: 'SEVQR P101 202612',
        client: client,
      );

      expect(result.paid, isFalse);
      expect(result.statusCode, 401);
      expect(result.errorMessage, isNotNull);
    });
  });
}
