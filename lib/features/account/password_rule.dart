/// What a new password has to be. The service checks its length again.
///
/// It follows the current advice (NIST SP 800-63B): length counts, no kinds of
/// characters are asked for, and what is guessed first is refused.
abstract final class PasswordRule {
  /// The fewest characters.
  static const int minLength = 10;

  /// Whether [password] will do for the account of [email].
  static bool accepts(String password, {required String email}) {
    if (password.length < minLength) return false;
    final text = password.toLowerCase();
    if (text.split('').toSet().length < 5) return false;
    if (_isRun(text)) return false;
    final name = email.split('@').first.toLowerCase();
    if (name.length >= 4 && text.replaceAll(name, '').length < 6) return false;
    return !_common.any((word) => text.replaceAll(word, '').length < 4);
  }

  /// Whether each character follows the one before, up or down, as in
  /// `1234567890`.
  static bool _isRun(String text) {
    var steps = 0;
    for (var i = 1; i < text.length; i++) {
      final step = (text.codeUnitAt(i) - text.codeUnitAt(i - 1)).abs();
      if (step == 1 || step == 9) steps++;
    }
    return steps >= text.length - 2;
  }

  /// Hardly anything besides one of these is no password.
  static const List<String> _common = <String>[
    'password',
    'passw0rd',
    'p@ssword',
    'p@ssw0rd',
    'qwertyuiop',
    'qwerty123',
    'asdfghjkl',
    '1q2w3e4r5t',
    '123456789',
    'iloveyou',
    'disciline',
    'welcome',
    'letmein',
  ];
}
