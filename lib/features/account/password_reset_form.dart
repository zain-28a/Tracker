import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../data/cloud/cloud_exception.dart';
import '../../ui/controls/controls.dart';
import '../settings/widgets/fading_text.dart';
import 'account_text.dart';
import 'cloud_account.dart';
import 'password_field.dart';
import 'password_rule.dart';

/// A new password in place of a forgotten one: first the address, then the code
/// that was sent there and the new password.
class PasswordResetForm extends StatefulWidget {
  /// Creates the form, filled in with [email].
  const PasswordResetForm({
    super.key,
    required this.account,
    required this.email,
    required this.onCancel,
  });

  /// The account.
  final CloudAccount account;

  /// The address typed so far.
  final String email;

  /// Goes back to signing in.
  final VoidCallback onCancel;

  @override
  State<PasswordResetForm> createState() => _PasswordResetFormState();
}

class _PasswordResetFormState extends State<PasswordResetForm> {
  late final TextEditingController _email = TextEditingController(text: widget.email);
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  String? _sentTo;
  bool _isWorking = false;
  CloudProblem? _problem;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isWorking) return;
    final sentTo = _sentTo;
    final email = sentTo ?? _email.text.trim();
    final CloudProblem? early;
    if (sentTo == null) {
      early = isAddress(email) ? null : CloudProblem.invalidEmail;
    } else if (_code.text.trim().isEmpty) {
      early = CloudProblem.wrongCode;
    } else {
      early = PasswordRule.accepts(_password.text, email: email) ? null : CloudProblem.weakPassword;
    }
    setState(() {
      _problem = early;
      _isWorking = early == null;
    });
    if (early != null) return;
    try {
      if (sentTo == null) {
        await widget.account.requestPasswordReset(email);
        if (mounted) setState(() => _sentTo = email);
      } else {
        await widget.account.resetPassword(email, _code.text, _password.text);
        TextInput.finishAutofillContext();
      }
    } on CloudException catch (error) {
      if (mounted) setState(() => _problem = error.problem);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sentTo = _sentTo;
    final problem = _problem;
    final text = problem == null ? null : problemText(context, problem, inForm: true);
    String? errorFor(CloudProblem field) => problem == field ? text : null;
    final isInField = const <CloudProblem>{
      CloudProblem.invalidEmail,
      CloudProblem.wrongCode,
      CloudProblem.weakPassword,
    }.contains(problem);
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            sentTo == null ? l10n.accountResetIntro : l10n.accountResetSent(AppFormat.ltr(sentTo)),
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (sentTo == null)
            TextFieldWell(
              semanticLabel: l10n.accountEmail,
              hint: l10n.accountEmail,
              controller: _email,
              errorText: errorFor(CloudProblem.invalidEmail),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => unawaited(_submit()),
              autocorrect: false,
              autofillHints: const <String>[AutofillHints.email],
              enabled: !_isWorking,
            )
          else ...<Widget>[
            TextFieldWell(
              semanticLabel: l10n.accountResetCode,
              hint: l10n.accountResetCode,
              controller: _code,
              errorText: errorFor(CloudProblem.wrongCode),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _passwordFocus.requestFocus(),
              autocorrect: false,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              enabled: !_isWorking,
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordField(
              label: l10n.accountNewPassword,
              hint: '${l10n.accountNewPassword} (${l10n.accountPasswordHint})',
              controller: _password,
              focusNode: _passwordFocus,
              errorText: errorFor(CloudProblem.weakPassword),
              isNew: true,
              onSubmitted: () => unawaited(_submit()),
              enabled: !_isWorking,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (text != null && !isInField) ...<Widget>[
            FadingText(text, announce: true, style: AppText.body),
            const SizedBox(height: AppSpacing.lg),
          ],
          PrimaryButton(
            label: _isWorking
                ? l10n.accountWorking
                : sentTo == null
                ? l10n.accountResetSend
                : l10n.accountResetSave,
            inScroller: true,
            onPressed: _isWorking ? null : () => unawaited(_submit()),
          ),
          const SizedBox(height: AppSpacing.md),
          GhostButton(label: l10n.actionCancel, onPressed: _isWorking ? null : widget.onCancel),
        ],
      ),
    );
  }
}
