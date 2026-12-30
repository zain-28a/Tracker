import 'package:disciline/features/account/password_rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('length counts, and what is guessed first is refused', () {
    bool accepts(String password) => PasswordRule.accepts(password, email: 'maryam@b.co');
    for (final weak in <String>[
      '',
      'Ab1!xyz89',
      'aaaaaaaaaaaa',
      '1212121212',
      '1234567890',
      '0987654321',
      'abcdefghijkl',
      'Password123',
      'qwertyuiop1',
      'Maryam12345',
    ]) {
      expect(accepts(weak), isFalse, reason: weak);
    }
    for (final good in <String>[
      'three quiet cups',
      'xK7mq2vTzr',
      'كلمة سر طويلة',
      'maryam likes tall trees',
    ]) {
      expect(accepts(good), isTrue, reason: good);
    }
  });
}
