class MoneyFormatter {
  MoneyFormatter._();

  static String formatPaise(
    int paise, {
    String symbol = '₹',
    bool showSign = false,
  }) {
    final isNegative = paise < 0;
    final absolutePaise = paise.abs();

    final rupees = absolutePaise ~/ 100;
    final remainingPaise = absolutePaise % 100;

    final formattedRupees = _formatIndianGrouping(rupees);
    final formattedPaise = remainingPaise.toString().padLeft(2, '0');

    final sign = isNegative
        ? '-'
        : showSign && paise > 0
        ? '+'
        : '';

    return '$sign$symbol$formattedRupees.$formattedPaise';
  }

  static String _formatIndianGrouping(int value) {
    final digits = value.toString();

    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    final remaining = digits.substring(0, digits.length - 3);

    final groups = <String>[];
    for (var end = remaining.length; end > 0; end -= 2) {
      final start = end - 2 < 0 ? 0 : end - 2;
      groups.insert(0, remaining.substring(start, end));
    }

    return '${groups.join(',')},$lastThree';
  }
}
