import 'dart:async';

import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../app/push_page.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_curves.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass.dart';
import '../../shell/shell_metrics.dart';
import 'details/auto_fill_section.dart';
import 'details/details_section.dart';
import 'editor_controller.dart';
import 'editor_draft.dart';
import 'editor_templates.dart';
import 'fields/fields_section.dart';
import 'goal/goal_section.dart';
import 'identity/identity_section.dart';
import 'schedule/schedule_section.dart';
import 'widgets/editor_section.dart';
import 'widgets/reveal.dart';

/// The form of the tracker editor over a ready [EditorController].
///
/// Leaving with unsaved changes never asks: the changes go, and a toast
/// brings the whole form back.
class EditorPage extends StatefulWidget {
  /// Creates the page. It disposes the controller it gets from [create].
  const EditorPage({super.key, required this.create, this.template});

  /// Makes the state of the form, once.
  final EditorController Function() create;

  /// The example the form opens with, if any.
  final EditorTemplate? template;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final EditorController _controller = widget.create();
  EditorDraft get _blank => _controller.baseline;
  late final TextEditingController _name = TextEditingController(text: _controller.tracker.name);
  final FocusNode _nameFocus = FocusNode();
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);
  final RejectSignal _rejected = RejectSignal();

  final GlobalKey _identityKey = GlobalKey();
  final GlobalKey _fieldsKey = GlobalKey();
  final GlobalKey _goalKey = GlobalKey();
  final GlobalKey _scheduleKey = GlobalKey();

  EditorTemplate? _template;
  EditorDraft? _templateDraft;
  bool _failed = false;
  UndoToastData? _toast;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncName);
    _scroll.addListener(() => _scrolled.value = _scroll.offset > 0.5);
  }

  bool _opened = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opened) return;
    _opened = true;
    final template = widget.template;
    if (template == null) return;
    // Before the first build, so the form appears filled in.
    _template = template;
    _templateDraft = _fill(template);
    _controller.draft = _templateDraft!;
  }

  /// The form with [template] in it. The link to a source that this device
  /// does not have is left out.
  EditorDraft _fill(EditorTemplate template) {
    final filled = template.fill(_blank, context.l10n, _controller.ids);
    final source = template.source;
    if (source == null || AppScope.of(context).autoFill.isSupported(source)) return filled;
    return filled.copyWith(tracker: filled.tracker.copyWith(autoFill: null));
  }

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    _nameFocus.dispose();
    _scroll.dispose();
    _scrolled.dispose();
    _rejected.dispose();
    super.dispose();
  }

  /// An example or an undo changes the name behind the field's back.
  void _syncName() {
    final name = _controller.tracker.name;
    if (_name.text != name) {
      _name.value = TextEditingValue(
        text: name,
        selection: TextSelection.collapsed(offset: name.length),
      );
    }
  }

  void _offerUndo(String message, VoidCallback undo) {
    final toast = UndoToastData(message: message, undoLabel: context.l10n.actionUndo, onUndo: undo);
    _toast = toast;
    UndoToastHost.of(context).show(toast);
  }

  void _markTemplate(EditorTemplate? template, EditorDraft? filled) => setState(() {
    _template = template;
    _templateDraft = filled;
  });

  void _useTemplate(EditorTemplate template) {
    final l10n = context.l10n;
    final before = _controller.draft;
    final previous = (_template, _templateDraft);
    // Nothing of the user's own is lost when only examples were tried.
    final untouched = before == _blank || before == _templateDraft;
    if (_template == template && before == _templateDraft) {
      // A second tap takes the example away again.
      _markTemplate(null, null);
      _controller.draft = _blank;
      return;
    }
    final filled = _fill(template);
    _markTemplate(template, filled);
    _controller.draft = filled;
    if (untouched) return;
    _offerUndo(l10n.editorTemplateApplied(template.name(l10n)), () {
      if (!mounted) return;
      _markTemplate(previous.$1, previous.$2);
      _controller.draft = before;
    });
  }

  Future<void> _save() async {
    if (!_controller.validate()) return _refuse();
    final navigator = Navigator.of(context);
    final app = AppScope.of(context);
    final feedback = app.feedback;
    final linkedBefore = _controller.original?.autoFill;
    FocusScope.of(context).unfocus();
    try {
      final saved = await _controller.save();
      if (saved == null) return;
      if (saved.autoFill case final source? when source != linkedBefore) {
        // An example comes with its link: what is still missing is asked for
        // now, and said on Today when it needs a page of the system.
        unawaited(app.autoFill.connect(source, openPages: false));
      }
      if (!mounted) return;
      feedback.play(FeedbackToken.success);
      navigator.pop(saved.id);
    } on Object {
      if (!mounted) return;
      feedback.play(FeedbackToken.error);
      setState(() => _failed = true);
      _scrollTo(null);
    }
  }

  void _refuse() {
    AppScope.of(context).feedback.play(FeedbackToken.error);
    _rejected.reject();
    final issues = _controller.issues;
    final GlobalKey first;
    if (issues.nameMissing) {
      first = _identityKey;
      _nameFocus.requestFocus();
    } else if (issues.fieldsMissing || issues.fields.isNotEmpty) {
      first = _fieldsKey;
    } else if (issues.goal != null) {
      first = _goalKey;
    } else {
      first = _scheduleKey;
    }
    // Once the message has its place in the layout.
    SchedulerBinding.instance.addPostFrameCallback((_) => _scrollTo(first));
  }

  /// Brings a section into view, clear of the top bar; the top when `null`.
  void _scrollTo(GlobalKey? key) {
    if (!mounted || !_scroll.hasClients) return;
    var offset = 0.0;
    if (key != null) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox) return;
      final top = box.localToGlobal(Offset.zero).dy;
      final clear = GlassTopBar.heightOf(context) + AppSpacing.md;
      final bottom = top + box.size.height;
      final view = MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom;
      if (top >= clear && bottom <= view) return;
      offset = _scroll.offset + top - clear;
    }
    offset = offset.clamp(0.0, _scroll.position.maxScrollExtent);
    if (MotionPolicy.of(context).allowsSpatial) {
      _scroll.animateTo(offset, duration: AppDurations.medium, curve: AppCurves.standard);
    } else {
      _scroll.jumpTo(offset);
    }
  }

  void _handlePop(bool didPop, Object? result) {
    if (!didPop) return;
    final host = UndoToastHost.of(context);
    if (!_controller.isDirty) {
      // An undo offered by this page has nothing left to act on.
      if (_toast != null && host.current == _toast) host.dismiss();
      return;
    }
    final navigator = Navigator.of(context);
    final old = _controller;
    final draft = old.draft;
    host.show(
      UndoToastData(
        message: context.l10n.editorDiscarded,
        undoLabel: context.l10n.actionUndo,
        onUndo: () {
          if (!navigator.mounted) return;
          pushPage<Object?>(
            navigator,
            (_) => EditorPage(
              create: () => EditorController(
                service: old.service,
                ids: old.ids,
                today: old.today,
                blank: old.baseline.tracker,
                original: old.original,
                fixedFieldIds: old.fixedFieldIds,
              )..draft = draft,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope<Object?>(
      onPopInvokedWithResult: _handlePop,
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _form(context),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: ShellMetrics.contentMaxWidth),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _scrolled,
                    builder: (context, scrolled, _) => GlassTopBar(
                      contentUnderneath: scrolled,
                      leading: Transform.translate(
                        offset: const Offset(-AppSpacing.sm, 0),
                        child: IconCircleButton(
                          icon: const GlyphIcon(Glyph.close, size: 14, stroke: 2.2),
                          semanticLabel: l10n.actionClose,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      trailing: RejectShake(
                        signal: _rejected,
                        child: PrimaryButton.compact(
                          label: l10n.actionSave,
                          onPressed: _save,
                          inScroller: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final hasField = _controller.draft.primary != null;
    final what = <Widget>[
      KeyedSubtree(
        key: _identityKey,
        child: IdentitySection(controller: _controller, name: _name, nameFocus: _nameFocus),
      ),
      const SizedBox(height: AppSpacing.xl),
      KeyedSubtree(
        key: _fieldsKey,
        child: FieldsSection(controller: _controller, onUndoable: _offerUndo),
      ),
    ];
    final how = <Widget>[
      Reveal(
        child: !hasField
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  KeyedSubtree(
                    key: _goalKey,
                    child: GoalSection(controller: _controller),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  KeyedSubtree(
                    key: _scheduleKey,
                    child: ScheduleSection(controller: _controller),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
      ),
      AutoFillSection(controller: _controller),
      DetailsSection(controller: _controller),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final bottom = MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xxl;
    return PageScroll(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        GlassTopBar.heightOf(context) + AppSpacing.xl,
        AppSpacing.screenMargin,
        bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 1040 : 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _heading(context),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: _column(what)),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(child: _column(how)),
                  ],
                )
              else ...<Widget>[...what, const SizedBox(height: AppSpacing.xl), ...how],
            ],
          ),
        ),
      ),
    );
  }

  Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: children,
  );

  Widget _heading(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              _controller.isNew ? l10n.editorTitleNew : l10n.editorTitleEdit,
              style: AppText.title,
            ),
          ),
          ErrorLine(_failed ? l10n.editorSaveFailed : null, inset: 0),
          if (_controller.isNew) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(l10n.editorTemplatesTitle, style: AppText.caption),
            Wrap(
              spacing: AppSpacing.sm,
              children: <Widget>[
                for (final template in EditorTemplate.values)
                  AppChip(
                    key: ValueKey<EditorTemplate>(template),
                    label: template.name(l10n),
                    color: Color(template.color),
                    selected: template == _template,
                    onPressed: () => _useTemplate(template),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
