import 'package:docbridgeconnect/features/pairing/services/pair_code_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PairCodeValidator Tests', () {
    test('valid 6-digit numeric codes pass validation', () {
      expect(PairCodeValidator.isValid('123456'), isTrue);
      expect(PairCodeValidator.isValid('987654'), isTrue);
      expect(PairCodeValidator.isValid('000000'), isTrue);
      expect(PairCodeValidator.getValidationError('123456'), isNull);
    });

    test('short numeric code 123 fails validation', () {
      expect(PairCodeValidator.isValid('123'), isFalse);
      expect(
        PairCodeValidator.getValidationError('123'),
        equals('Pairing code must be exactly 6 digits.'),
      );
    });

    test('short numeric code 000 fails validation', () {
      expect(PairCodeValidator.isValid('000'), isFalse);
      expect(
        PairCodeValidator.getValidationError('000'),
        equals('Pairing code must be exactly 6 digits.'),
      );
    });

    test('alphanumeric string ABCDE1 fails validation', () {
      expect(PairCodeValidator.isValid('ABCDE1'), isFalse);
      expect(
        PairCodeValidator.getValidationError('ABCDE1'),
        equals('Pairing code must contain digits only.'),
      );
    });

    test('mixed string 12AB34 fails validation', () {
      expect(PairCodeValidator.isValid('12AB34'), isFalse);
      expect(
        PairCodeValidator.getValidationError('12AB34'),
        equals('Pairing code must contain digits only.'),
      );
    });

    test('empty string fails validation', () {
      expect(PairCodeValidator.isValid(''), isFalse);
      expect(
        PairCodeValidator.getValidationError(''),
        equals('Pairing code cannot be empty.'),
      );
    });
  });
}
