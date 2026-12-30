import 'dart:async';

import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../data/cloud/cloud_exception.dart';
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass_bars.dart';
import '../settings/widgets/fading_text.dart';
import '../settings/widgets/task_row.dart';
import 'account_text.dart';
import 'cloud_account.dart';
import 'delete_account_form.dart';
import 'password_field.dart';
import 'password_reset_form.dart';
import 'password_rule.dart';

/// Signing in, and how the sync with the account stands.
class AccountPage extends StatelessWidget {
  /// Creates the page for [account].
  const AccountPage({super.key, required this.account});

  /// The account.
  final CloudAccount account;

  static const double _maxWidth = 560;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: <Widget>[
        Positioned.fill(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              GlassTopBar.heightOf(context) + AppSpacing.lg,
              AppSpacing.screenMargin,
              MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xxl,
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: ListenableBuilder(
                  listenable: account,
                  builder: (context, _) => account.isSignedIn
                      ? _SignedIn(account: account)
                      : _SignInForm(account: account),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: GlassTopBar(leading: _title(context)),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _title(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      IconCircleButton(
        // The bar runs left to right in both languages, so back points left.
        icon: const RotatedBox(
          quarterTurns: 2,
          child: GeometryLtr(child: GlyphIcon(Glyph.chevron, size: 16)),
        ),
        semanticLabel: context.l10n.actionBack,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Semantics(
          header: true,
          child: ReadingDirection(
            child: Text(
              context.l10n.accountTitle,
              style: AppText.heading,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    ],
  );
}

class _SignedIn extends StatefulWidget {
  const _SignedIn({required this.account});

  final CloudAccount account;

  @override
  State<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends State<_SignedIn> {
  bool _deletes = false;

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    if (_deletes) {
      return DeleteAccountForm(account: account, onCancel: () => setState(() => _deletes = false));
    }
    final l10n = context.l10n;
    final belongsElsewhere = account.problem == CloudProblem.otherAccount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GroupedList(
          children: <Widget>[
            GroupedRow(title: AppFormat.ltr(account.email ?? ''), subtitle: l10n.accountSignedInAs),
            TaskRow(
              title: belongsElsewhere ? l10n.accountStatus : l10n.accountSyncNow,
              hint: l10n.accountSyncNowHint,
              status: syncText(context, account),
              onPressed: () => unawaited(account.sync()),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        if (belongsElsewhere) ...<Widget>[
          PrimaryButton(
            label: l10n.accountAddHere,
            inScroller: true,
            onPressed: account.isSyncing ? null : () => unawaited(account.addToThisAccount()),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        GhostButton(label: l10n.accountSignOut, onPressed: () => unawaited(account.signOut())),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.accountSignOutHint, style: AppText.meta, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xxl),
        GhostButton(label: l10n.accountDelete, onPressed: () => setState(() => _deletes = true)),
      ],
    );
  }
}

class _SignInForm extends StatefulWidget {
  const _SignInForm({required this.account});

  final CloudAccount account;

  @override
  State<_SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<_SignInForm> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  bool _creates = false;
  bool _resets = false;
  bool _isWorking = false;
  String? _sentTo;

  /// Why the session ended, until the user tries something.
  late CloudProblem? _problem = widget.account.problem;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isWorking) return;
    final email = _email.text.trim();
    final password = _password.text;
    final CloudProblem? early;
    if (!isAddress(email)) {
      early = CloudProblem.invalidEmail;
    } else if (_creates && !PasswordRule.accepts(password, email: email)) {
      early = CloudProblem.weakPassword;
    } else {
      early = password.isEmpty ? CloudProblem.wrongCredentials : null;
    }
    setState(() {
      _problem = early;
      _sentTo = null;
      _isWorking = early == null;
    });
    if (early != null) return;
    try {
      if (!_creates) {
        await widget.account.signIn(email, password);
      } else if (!await widget.account.signUp(email, password) && mounted) {
        setState(() {
          _sentTo = email;
          _creates = false;
        });
      }
      // Lets the device offer to keep the password.
      TextInput.finishAutofillContext();
    } on CloudException catch (error) {
      if (mounted) setState(() => _problem = error.problem);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  bool _concerns(Set<CloudProblem> problems) => problems.contains(_problem);

  @override
  Widget build(BuildContext context) {
    if (_resets) {
      return PasswordResetForm(
        account: widget.account,
        email: _email.text.trim(),
        onCancel: () => setState(() => _resets = false),
      );
    }
    final l10n = context.l10n;
    final problem = _problem;
    final text = problem == null ? null : problemText(context, problem, inForm: true);
    final byEmail = _concerns(const <CloudProblem>{
      CloudProblem.invalidEmail,
      CloudProblem.emailTaken,
    });
    final byPassword = _concerns(const <CloudProblem>{
      CloudProblem.weakPassword,
      CloudProblem.wrongCredentials,
    });
    final note = !byEmail && !byPassword && text != null
        ? text
        : _sentTo != null
        ? l10n.accountConfirm(AppFormat.ltr(_sentTo!))
        : widget.account.wasDeleted
        ? l10n.accountDeleted
        : null;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(l10n.accountIntro, style: AppText.body),
          const SizedBox(height: AppSpacing.xl),
          SegmentedControl<bool>(
            segments: <Segment<bool>>[
              Segment<bool>(value: false, label: l10n.accountSignIn),
              Segment<bool>(value: true, label: l10n.accountSignUp),
            ],
            selected: _creates,
            onChanged: (creates) => setState(() {
              _creates = creates;
              _problem = null;
            }),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFieldWell(
            semanticLabel: l10n.accountEmail,
            hint: l10n.accountEmail,
            controller: _email,
            errorText: byEmail ? text : null,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _passwordFocus.requestFocus(),
            autocorrect: false,
            autofillHints: const <String>[AutofillHints.email],
            enabled: !_isWorking,
          ),
          const SizedBox(height: AppSpacing.md),
          PasswordField(
            label: l10n.accountPassword,
            hint: _creates
                ? '${l10n.accountPassword} (${l10n.accountPasswordHint})'
                : l10n.accountPassword,
            controller: _password,
            focusNode: _passwordFocus,
            errorText: byPassword ? text : null,
            isNew: _creates,
            onSubmitted: () => unawaited(_submit()),
            enabled: !_isWorking,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (note != null) ...<Widget>[
            FadingText(note, announce: true, style: AppText.body),
            const SizedBox(height: AppSpacing.lg),
          ],
          PrimaryButton(
            label: _isWorking
                ? l10n.accountWorking
                : _creates
                ? l10n.accountSignUp
                : l10n.accountSignIn,
            inScroller: true,
            onPressed: _isWorking ? null : () => unawaited(_submit()),
          ),
          if (!_creates && widget.account.resetsPasswords) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            GhostButton(
              label: l10n.accountForgot,
              onPressed: _isWorking ? null : () => setState(() => _resets = true),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(l10n.accountMergeNote, style: AppText.meta, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
