import 'dart:convert';
import 'package:http/http.dart' as http;

import 'vietqr_service.dart';

class SepayCheckResult {
  final bool paid;
  final int? statusCode;
  final String? transactionId;
  final String? errorMessage;

  const SepayCheckResult({
    required this.paid,
    this.statusCode,
    this.transactionId,
    this.errorMessage,
  });
}

class SepayService {
  SepayService._();

  static const _requestTimeout = Duration(seconds: 10);
  static const _vietnamOffset = Duration(hours: 7);
  static const _clockSkewTolerance = Duration(minutes: 2);

  /// Parse SePay monetary values which API v1 returns as decimal strings (e.g. "105000.00").
  static double parseAmount(dynamic raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) {
      final cleaned = raw.replaceAll(',', '').trim();
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  /// Parse SePay `transaction_date` ("YYYY-MM-DD HH:MM:SS" in Vietnam UTC+7) into UTC.
  static DateTime? parseVietnamDateUtc(dynamic raw) {
    if (raw is! String) return null;
    final text = raw.trim();
    if (text.isEmpty) return null;

    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2}):(\d{2})$',
    ).firstMatch(text);
    if (match != null) {
      final localVn = DateTime.utc(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
        int.parse(match.group(4)!),
        int.parse(match.group(5)!),
        int.parse(match.group(6)!),
      );
      return localVn.subtract(_vietnamOffset);
    }

    final parsed = DateTime.tryParse(text);
    if (parsed == null) return null;
    return parsed.isUtc ? parsed : parsed.toUtc();
  }

  /// Format UTC [DateTime] as `YYYY-MM-DD` in Vietnam time (UTC+7) for SePay filters.
  static String formatVietnamDateParam(DateTime dt) {
    final vn = dt.toUtc().add(_vietnamOffset);
    final y = vn.year.toString().padLeft(4, '0');
    final m = vn.month.toString().padLeft(2, '0');
    final d = vn.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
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
    DateTime? createdAfter,
    Set<String> excludedTransactionIds = const {},
  }) {
    if (expectedAmount <= 0) return false;

    final txId = '${tx['id'] ?? ''}'.trim();
    if (txId.isNotEmpty && excludedTransactionIds.contains(txId)) {
      return false;
    }

    if (createdAfter != null) {
      final txUtc = parseVietnamDateUtc(tx['transaction_date']);
      if (txUtc != null) {
        final earliestAllowed = createdAfter.toUtc().subtract(_clockSkewTolerance);
        if (txUtc.isBefore(earliestAllowed)) {
          return false;
        }
      }
    }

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
    DateTime? createdAfter,
    Set<String> excludedTransactionIds = const {},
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
      final queryParams = <String, String>{
        'account_number': acc,
        'limit': '20',
        if (createdAfter != null)
          'transaction_date_min': formatVietnamDateParam(
            createdAfter.subtract(const Duration(days: 1)),
          ),
      };
      final uri = Uri.https(
        'my.sepay.vn',
        '/userapi/transactions/list',
        queryParams,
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
          createdAfter: createdAfter,
          excludedTransactionIds: excludedTransactionIds,
        )) {
          final txId = '${tx['id'] ?? ''}'.trim();
          return SepayCheckResult(
            paid: true,
            statusCode: 200,
            transactionId: txId.isEmpty ? null : txId,
          );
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
    DateTime? createdAfter,
    Set<String> excludedTransactionIds = const {},
    http.Client? client,
  }) async {
    final result = await checkPayment(
      sepayToken: sepayToken,
      accountNumber: accountNumber,
      expectedAmount: expectedAmount,
      transferContent: transferContent,
      createdAfter: createdAfter,
      excludedTransactionIds: excludedTransactionIds,
      client: client,
    );
    return result.paid;
  }
}
