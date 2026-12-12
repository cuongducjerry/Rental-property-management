class VietQrService {
  VietQrService._();

  static String? buildQrUrl({
    required String bankBin,
    required String accountNumber,
    required int amount,
    required String addInfo,
    String accountName = '',
  }) {
    final bin = bankBin.trim();
    final acc = accountNumber.trim();
    if (bin.isEmpty || acc.isEmpty || amount <= 0) return null;

    final query = <String, String>{
      'amount': '$amount',
      'addInfo': sanitizeTransferContent(addInfo),
      if (accountName.trim().isNotEmpty) 'accountName': accountName.trim(),
    };

    return Uri.https(
      'img.vietqr.io',
      '/image/$bin-$acc-compact2.png',
      query,
    ).toString();
  }

  /// Short deterministic 4-char alphanumeric code per invoice creation timestamp.
  static String invoiceTag(DateTime createdAt) {
    const modulus = 36 * 36 * 36 * 36;
    final val = createdAt.toUtc().millisecondsSinceEpoch.abs() % modulus;
    return val.toRadixString(36).padLeft(4, '0').toUpperCase();
  }

  static String buildTransferContent({
    required String roomName,
    required String month,
    bool requireSepayPrefix = false,
    DateTime? createdAt,
  }) {
    final cleanMonth = month.trim().replaceAll('-', '');
    final tagPart = createdAt != null ? ' ${invoiceTag(createdAt)}' : '';
    final base = sanitizeTransferContent('${roomName.trim()} $cleanMonth$tagPart');
    if (requireSepayPrefix && !base.toUpperCase().startsWith('SEVQR')) {
      return base.isEmpty ? 'SEVQR' : 'SEVQR $base';
    }
    return base;
  }

  static String sanitizeTransferContent(String raw) {
    final ascii = _removeDiacritics(raw.trim());
    return ascii.replaceAll(RegExp(r'[^A-Za-z0-9\s\-_]'), '').trim();
  }

  static String _removeDiacritics(String input) {
    const map = {
      'à': 'a', 'á': 'a', 'ạ': 'a', 'ả': 'a', 'ã': 'a',
      'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ậ': 'a', 'ẩ': 'a', 'ẫ': 'a',
      'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ặ': 'a', 'ẳ': 'a', 'ẵ': 'a',
      'è': 'e', 'é': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e',
      'ê': 'e', 'ề': 'e', 'ế': 'e', 'ệ': 'e', 'ể': 'e', 'ễ': 'e',
      'ì': 'i', 'í': 'i', 'ị': 'i', 'ỉ': 'i', 'ĩ': 'i',
      'ò': 'o', 'ó': 'o', 'ọ': 'o', 'ỏ': 'o', 'õ': 'o',
      'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ộ': 'o', 'ổ': 'o', 'ỗ': 'o',
      'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ợ': 'o', 'ở': 'o', 'ỡ': 'o',
      'ù': 'u', 'ú': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u',
      'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ự': 'u', 'ử': 'u', 'ữ': 'u',
      'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
      'đ': 'd',
      'À': 'A', 'Á': 'A', 'Ạ': 'A', 'Ả': 'A', 'Ã': 'A',
      'Â': 'A', 'Ầ': 'A', 'Ấ': 'A', 'Ậ': 'A', 'Ẩ': 'A', 'Ẫ': 'A',
      'Ă': 'A', 'Ằ': 'A', 'Ắ': 'A', 'Ặ': 'A', 'Ẳ': 'A', 'Ẵ': 'A',
      'È': 'E', 'É': 'E', 'Ẹ': 'E', 'Ẻ': 'E', 'Ẽ': 'E',
      'Ê': 'E', 'Ề': 'E', 'Ế': 'E', 'Ệ': 'E', 'Ể': 'E', 'Ễ': 'E',
      'Ì': 'I', 'Í': 'I', 'Ị': 'I', 'Ỉ': 'I', 'Ĩ': 'I',
      'Ò': 'O', 'Ó': 'O', 'Ọ': 'O', 'Ỏ': 'O', 'Õ': 'O',
      'Ô': 'O', 'Ồ': 'O', 'Ố': 'O', 'Ộ': 'O', 'Ổ': 'O', 'Ỗ': 'O',
      'Ơ': 'O', 'Ờ': 'O', 'Ớ': 'O', 'Ợ': 'O', 'Ở': 'O', 'Ỡ': 'O',
      'Ù': 'U', 'Ú': 'U', 'Ụ': 'U', 'Ủ': 'U', 'Ũ': 'U',
      'Ư': 'U', 'Ừ': 'U', 'Ứ': 'U', 'Ự': 'U', 'Ử': 'U', 'Ữ': 'U',
      'Ỳ': 'Y', 'Ý': 'Y', 'Ỵ': 'Y', 'Ỷ': 'Y', 'Ỹ': 'Y',
      'Đ': 'D',
    };
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      buffer.write(map[ch] ?? ch);
    }
    return buffer.toString();
  }
}
