import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';

final RegExp _address = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Whether [text] has the form of an email address.
bool isAddress(String text) => _address.hasMatch(text);

/// A field for a password, with a button that shows what was typed.
class PasswordField extends StatefulWidget {
  /// Creates the field.
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    required this.onSubmitted,
    this.hint,
    this.focusNode,
    this.errorText,
    this.isNew = false,
    this.enabled = true,
  });

  /// Names the field.
  final String label;

  /// Holds the password.
  final TextEditingController controller;

  /// Called when the keyboard's action is pressed.
  final VoidCallback onSubmitted;

  /// Shown while it is empty, in place of [label].
  final String? hint;

  /// Controls focus from outside.
  final FocusNode? focusNode;

  /// Why the password was not accepted.
  final String? errorText;

  /// Whether a new password is chosen here, and not the present one asked for.
  final bool isNew;

  /// Whether it can be edited.
  final bool enabled;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _isVisible = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      TextFieldWell(
        semanticLabel: widget.label,
        hint: widget.hint ?? widget.label,
        controller: widget.controller,
        focusNode: widget.focusNode,
        errorText: widget.errorText,
        obscureText: !_isVisible,
        autocorrect: false,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => widget.onSubmitted(),
        autofillHints: <String>[widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
        enabled: widget.enabled,
      ),
      const SizedBox(height: AppSpacing.sm),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: GhostButton(
          compact: true,
          label: _isVisible ? context.l10n.accountPasswordHide : context.l10n.accountPasswordShow,
          onPressed: () => setState(() => _isVisible = !_isVisible),
        ),
      ),
    ],
  );
}
