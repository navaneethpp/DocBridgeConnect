class PairCodeValidator {
  PairCodeValidator._();

  static final _pairCodeRegExp = RegExp(r'^\d{6}$');

  /// Returns `true` if [code] contains exactly 6 numeric digits.
  static bool isValid(String code) {
    return _pairCodeRegExp.hasMatch(code.trim());
  }

  /// Validates [code] and returns an error message if invalid, or `null` if valid.
  static String? getValidationError(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      return 'Pairing code cannot be empty.';
    }
    if (trimmed.length != 6) {
      return 'Pairing code must be exactly 6 digits.';
    }
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) {
      return 'Pairing code must contain digits only.';
    }
    return null;
  }
}
