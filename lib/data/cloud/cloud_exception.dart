/// Why something with the account did not work, as far as the user can act on it.
enum CloudProblem {
  /// The service cannot be reached.
  offline,

  /// The service answered with a failure of its own.
  service,

  /// The email address or the password is wrong.
  wrongCredentials,

  /// The address has not been confirmed yet.
  unconfirmed,

  /// There is an account with this address already.
  emailTaken,

  /// This is no email address.
  invalidEmail,

  /// The password is too short or too easy.
  weakPassword,

  /// The code from the email is wrong, was used, or is too old.
  wrongCode,

  /// The service takes no new accounts.
  signUpsClosed,

  /// The account holds as much as it may.
  accountFull,

  /// Too many attempts in a short time.
  tooManyAttempts,

  /// The user has to sign in again.
  sessionEnded,

  /// The data here was synced with another account.
  otherAccount,

  /// The account was used by a newer version of the app.
  needsUpdate,
}

/// Thrown by everything that talks to the cloud service.
class CloudException implements Exception {
  /// Creates the error. [detail] is for logs and never shown.
  const CloudException(this.problem, [this.detail = '']);

  /// The kind of problem.
  final CloudProblem problem;

  /// What the service said.
  final String detail;

  @override
  String toString() => 'CloudException(${problem.name}): $detail';
}
