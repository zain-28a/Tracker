import 'package:flutter/material.dart'
    show InputBorder, InputDecoration, Material, MaterialType, TextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/well.dart';

/// A text field cut into the surface. Its edge brightens while it has focus.
class TextFieldWell extends StatefulWidget {
  /// Creates a field.
  const TextFieldWell({
    super.key,
    required this.semanticLabel,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.autofocus = false,
    this.enabled = true,
    this.textDirection,
    this.obscureText = false,
    this.autocorrect = true,
    this.autofillHints,
  });

  /// Names the field for assistive technology.
  final String semanticLabel;

  /// Holds the text.
  final TextEditingController? controller;

  /// Controls focus from outside.
  final FocusNode? focusNode;

  /// Shown while the field is empty.
  final String? hint;

  /// A short sentence under the field when its text was not accepted.
  final String? errorText;

  /// Called on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard's action is pressed.
  final ValueChanged<String>? onSubmitted;

  /// The keyboard to show.
  final TextInputType? keyboardType;

  /// The keyboard's action key.
  final TextInputAction? textInputAction;

  /// Automatic capitals.
  final TextCapitalization textCapitalization;

  /// Filters on what can be typed.
  final List<TextInputFormatter>? inputFormatters;

  /// The most characters accepted. No counter is shown.
  final int? maxLength;

  /// The fewest lines shown.
  final int? minLines;

  /// The most lines shown before the text scrolls; `null` for no limit.
  final int? maxLines;

  /// Takes focus when first shown.
  final bool autofocus;

  /// Whether the text can be edited.
  final bool enabled;

  /// Overrides the reading direction, for text such as codes.
  final TextDirection? textDirection;

  /// Hides what is typed, for passwords.
  final bool obscureText;

  /// Whether the keyboard corrects and suggests. Turn it off for addresses.
  final bool autocorrect;

  /// What the device may fill in by itself.
  final Iterable<String>? autofillHints;

  @override
  State<TextFieldWell> createState() => _TextFieldWellState();
}

class _TextFieldWellState extends State<TextFieldWell> with SingleTickerProviderStateMixin {
  late final SpringController _focus = SpringController(vsync: this);
  FocusNode? _ownNode;

  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  void _handleFocus() => _focus.animateTo(
    _node.hasFocus ? 1 : 0,
    spring: AppSprings.effects,
    policy: MotionPolicy.of(context),
  );

  @override
  void initState() {
    super.initState();
    _node.addListener(_handleFocus);
  }

  @override
  void didUpdateWidget(TextFieldWell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    (oldWidget.focusNode ?? _ownNode)?.removeListener(_handleFocus);
    _node.addListener(_handleFocus);
    _focus.jumpTo(_node.hasFocus ? 1 : 0);
  }

  @override
  void dispose() {
    _node.removeListener(_handleFocus);
    _ownNode?.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.errorText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Well(
          radius: AppRadii.field,
          glow: _focus,
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              label: widget.semanticLabel,
              child: TextField(
                controller: widget.controller,
                focusNode: _node,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                textCapitalization: widget.textCapitalization,
                inputFormatters: <TextInputFormatter>[
                  ...?widget.inputFormatters,
                  if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
                ],
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                autofocus: widget.autofocus,
                enabled: widget.enabled,
                textDirection: widget.textDirection,
                obscureText: widget.obscureText,
                autocorrect: widget.autocorrect,
                enableSuggestions: widget.autocorrect,
                // What is hidden, or no words, is nothing for the keyboard to learn.
                enableIMEPersonalizedLearning: widget.autocorrect && !widget.obscureText,
                autofillHints: widget.autofillHints,
                style: AppText.field.copyWith(
                  color: widget.enabled ? AppColors.ink : AppColors.muted,
                ),
                cursorColor: AppColors.ink,
                cursorWidth: 2,
                cursorRadius: const Radius.circular(1),
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  hintText: widget.hint,
                  hintStyle: AppText.field.copyWith(color: AppColors.faint),
                ),
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 14, top: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(error, style: AppText.caption.copyWith(color: AppColors.ink)),
            ),
          ),
      ],
    );
  }
}
