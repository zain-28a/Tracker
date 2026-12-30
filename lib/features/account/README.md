# features/account

Only in a build that names a cloud service (`CloudConfig`); without one, `AppServices.cloud` is `null` and
none of this is shown.

- `cloud_account.dart`: `CloudAccount`, who is signed in, when to sync and how it went.
- `account_section.dart`: the row in the settings.
- `account_page.dart`: signing in, creating an account, the state of the sync, signing out.
- `delete_account_form.dart`: deleting the account, after the password.
- `password_reset_form.dart`: a new password with a code from an email, where the project sends them.
- `password_field.dart`, `password_rule.dart`: the field, and what a new password has to be.
- `account_text.dart`: problems and the state of the sync in words.
- `l10n/`: the strings, keys prefixed `account`.
