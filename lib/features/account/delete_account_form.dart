import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../data/cloud/cloud_exception.dart';
import '../../ui/controls/controls.dart';
import '../settings/widgets/fading_text.dart';
import 'account_text.dart';
import 'cloud_account.dart';
import 'password_field.dart';

/// Says what deleting the account means, and asks for the password first. Once it
/// is done nobody is signed in, and the page shows the way to sign in again.
class DeleteAccountForm extends StatefulWidget {
  /// Creates the form.
  const DeleteAccountForm({super.key, required this.account, required this.onCancel});

  /// The account.
  final CloudAccount account;

  /// Goes back without deleting anything.
  final VoidCallback onCancel;

  @override
  State<DeleteAccountForm> createState() => _DeleteAccountFormState();
}

class _DeleteAccountFormState extends State<DeleteAccountForm> {
  final TextEditingController _password = TextEditingController();
  bool _isWorking = false;
  bool _isEmpty = false;
  CloudProblem? _problem;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isWorking) return;
    setState(() {
      _problem = null;
      _isEmpty = _password.text.isEmpty;
      _isWorking = !_isEmpty;
    });
    if (_isEmpty) return;
    try {
      await widget.account.deleteAccount(_password.text);
    } on CloudException catch (error) {
      if (mounted) setState(() => _problem = error.problem);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final problem = _problem;
    final isWrong = problem == CloudProblem.wrongCredentials;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(l10n.accountDeleteIntro, style: AppText.body),
        const SizedBox(height: AppSpacing.xl),
        PasswordField(
          label: l10n.accountDeletePassword,
          controller: _password,
          errorText: _isEmpty
              ? l10n.accountProblemPasswordEmpty
              : isWrong
              ? l10n.accountProblemPasswordWrong
              : null,
          onSubmitted: () => unawaited(_submit()),
          enabled: !_isWorking,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (problem != null && !isWrong) ...<Widget>[
          FadingText(
            problemText(context, problem, inForm: true),
            announce: true,
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        PrimaryButton(
          label: _isWorking ? l10n.accountWorking : l10n.accountDelete,
          inScroller: true,
          onPressed: _isWorking ? null : () => unawaited(_submit()),
        ),
        const SizedBox(height: AppSpacing.md),
        GhostButton(label: l10n.actionCancel, onPressed: _isWorking ? null : widget.onCancel),
      ],
    );
  }
}
