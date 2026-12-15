import 'package:abinci/core/utils/email_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateEmail', () {
    test('rejects empty and malformed addresses', () {
      expect(validateEmail(' '), isNotNull);
      expect(validateEmail('user@'), isNotNull);
      expect(validateEmail('user @example.com'), isNotNull);
      expect(validateEmail('user@example'), isNotNull);
    });

    test('accepts a complete address with surrounding whitespace', () {
      expect(validateEmail(' user@example.com '), isNull);
    });
  });
}
