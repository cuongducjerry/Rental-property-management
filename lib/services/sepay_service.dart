import 'dart:convert';
import 'package:http/http.dart' as http;

import 'vietqr_service.dart';

class SepayCheckResult {
  final bool paid;
  final int? statusCode;
  final String? errorMessage;

  const SepayCheckResult({
    required this.paid,
    this.statusCode,
    this.errorMessage,
  });
}

class SepayService {
  SepayService._();

  static const _requestTimeout = Duration(seconds: 10);

  /// Parse SePay monetary values which API v1 returns as decimal strings (e.g. "105000.00").
  static double parseAmount(dynamic raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) {
      final cleaned = raw.replaceAll(',', '').trim();
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  /// Normalize transfer content to lowercase alphanumeric for bank-agnostic matching.
  static String normalizeForMatch(String raw) {
    final ascii = VietQrService.sanitizeTransferContent(raw).toLowerCase();
    return ascii.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// Check whether a single SePay transaction object matches the expected payment.
  static bool matchesTransaction(
    Map<String, dynamic> tx, {
    required int expectedAmount,
    required String transferContent,
  }) {
    if (expectedAmount <= 0) return false;

    final amountIn = parseAmount(tx['amount_in']);
    if (amountIn < expectedAmount) return false;

    final contentNorm = normalizeForMatch(
      tx['transaction_content'] as String? ?? '',
    );
    if (contentNorm.isEmpty) return false;

    final expectedNorm = normalizeForMatch(transferContent);
    if (expectedNorm.isEmpty) return false;

    if (contentNorm.contains(expectedNorm)) return true;

    if (expectedNorm.startsWith('sevqr')) {
      final coreNorm = expectedNorm.substring(5);
      if (coreNorm.isNotEmpty && contentNorm.contains(coreNorm)) {
        return true;
      }
    }

    return false;
  }

  /// Check recent transactions from SePay API v1 and return detailed status.
  static Future<SepayCheckResult> checkPayment({
    required String sepayToken,
    required String accountNumber,
    required int expectedAmount,
    required String transferContent,
    http.Client? client,
  }) async {
    final token = sepayToken.trim();
    final acc = accountNumber.trim();
    if (token.isEmpty || acc.isEmpty || expectedAmount <= 0) {
      return const SepayCheckResult(
        paid: false,
        errorMessage: 'Thiếu SePay Token hoặc số tài khoản ngân hàng.',
      );
    }

    final ownsClient = client == null;
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.https(
        'my.sepay.vn',
        '/userapi/transactions/list',
        {
          'account_number': acc,
          'limit': '20',
        },
      );
      final response = await httpClient.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(_requestTimeout);

      if (response.statusCode == 401 || response.statusCode == 403) {
        return SepayCheckResult(
          paid: false,
          statusCode: response.statusCode,
          errorMessage: 'SePay API Token không hợp lệ hoặc hết quyền (${response.statusCode}).',
        );
      }

      if (response.statusCode != 200) {
        return SepayCheckResult(
          paid: false,
          statusCode: response.statusCode,
          errorMessage: 'Lỗi máy chủ SePay (HTTP ${response.statusCode}).',
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        return const SepayCheckResult(
          paid: false,
          statusCode: 200,
          errorMessage: 'Phản hồi từ SePay không đúng định dạng.',
        );
      }

      final transactions = data['transactions'];
      if (transactions is! List) {
        return const SepayCheckResult(paid: false, statusCode: 200);
      }

      for (final tx in transactions) {
        if (tx is! Map<String, dynamic>) continue;
        if (matchesTransaction(
          tx,
          expectedAmount: expectedAmount,
          transferContent: transferContent,
        )) {
          return const SepayCheckResult(paid: true, statusCode: 200);
        }
      }
      return const SepayCheckResult(paid: false, statusCode: 200);
    } catch (_) {
      return const SepayCheckResult(
        paid: false,
        errorMessage: 'Không thể kết nối tới SePay. Đang thử lại...',
      );
    } finally {
      if (ownsClient) httpClient.close();
    }
  }

  /// Convenience boolean wrapper around [checkPayment].
  static Future<bool> checkPaid({
    required String sepayToken,
    required String accountNumber,
    required int expectedAmount,
    required String transferContent,
    http.Client? client,
  }) async {
    final result = await checkPayment(
      sepayToken: sepayToken,
      accountNumber: accountNumber,
      expectedAmount: expectedAmount,
      transferContent: transferContent,
      client: client,
    );
    return result.paid;
  }
}
