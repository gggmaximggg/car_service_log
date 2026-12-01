import 'package:car_service_log/core/auth/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Rejects malformed emails and accepts a trimmed address', () {
    for (final value in ['', 'a', '@host.com', 'a@', 'a b@host.com']) {
      expect(Validators.email(value), isNotNull, reason: value);
    }
    expect(Validators.email(' user@example.com '), isNull);
  });
  test(
    'Login accepts an existing short password; new password enforces minimum',
    () {
      expect(Validators.requiredPassword('abc'), isNull);
      expect(Validators.newPassword('abc'), isNotNull);
      expect(Validators.newPassword('abcdef'), isNull);
    },
  );
}
