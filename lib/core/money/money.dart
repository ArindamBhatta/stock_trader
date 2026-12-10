/// Money helpers.
///
/// Every amount in the app is an `int` in **paise** (1 rupee = 100 paise).
/// Integer arithmetic is exact, so wallet, holdings and order values never
/// pick up the rounding drift that `double` would cause. Percentages are
/// `int` **basis points** (1% = 100 bps), so they are computed exactly too.
/// Doubles never take part in money maths.
abstract final class Money {
  static const int paisePerRupee = 100;

  /// Integer division rounded half away from zero (`7/2 = 4`, `-7/2 = -4`).
  static int roundDiv(int numerator, int denominator) {
    assert(denominator != 0, 'denominator must not be zero');
    final negative = (numerator < 0) != (denominator < 0);
    final n = numerator.abs();
    final d = denominator.abs();
    final q = (2 * n + d) ~/ (2 * d);
    return negative ? -q : q;
  }

  /// `part / whole` in basis points, rounded half away from zero.
  /// Returns 0 when [whole] is 0, because there is nothing to compare against.
  static int ratioBps(int part, int whole) =>
      whole == 0 ? 0 : roundDiv(part * 10000, whole);

  /// Formats paise as Indian rupees with lakh/crore grouping:
  /// `12345678` -> `₹1,23,456.78`.
  static String formatInr(
    int paise, {
    bool showPlusSign = false,
    bool withSymbol = true,
  }) {
    final sign = paise < 0 ? '-' : (showPlusSign && paise > 0 ? '+' : '');
    final abs = paise.abs();
    final rupees = abs ~/ paisePerRupee;
    final fraction = (abs % paisePerRupee).toString().padLeft(2, '0');
    return '$sign${withSymbol ? '₹' : ''}${_groupIndian(rupees)}.$fraction';
  }

  /// Formats basis points as a percentage: `123` -> `1.23%`.
  static String formatBps(int bps, {bool showPlusSign = true}) {
    final sign = bps < 0 ? '-' : (showPlusSign && bps > 0 ? '+' : '');
    final abs = bps.abs();
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}%';
  }

  static String _groupIndian(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(',')},$last3';
  }
}
