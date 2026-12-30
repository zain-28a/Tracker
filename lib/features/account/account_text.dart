import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../data/cloud/cloud_exception.dart';
import '../settings/widgets/date_text.dart';
import 'cloud_account.dart';

/// [problem] in words. In a form nothing is saved yet, so being [inForm] tells
/// a missing connection differently.
String problemText(BuildContext context, CloudProblem problem, {bool inForm = false}) {
  final l10n = context.l10n;
  return switch (problem) {
    CloudProblem.offline when inForm => l10n.accountProblemOfflineForm,
    CloudProblem.offline => l10n.accountProblemOffline,
    CloudProblem.service => l10n.accountProblemService,
    CloudProblem.wrongCredentials => l10n.accountProblemCredentials,
    CloudProblem.unconfirmed => l10n.accountProblemUnconfirmed,
    CloudProblem.emailTaken => l10n.accountProblemTaken,
    CloudProblem.invalidEmail => l10n.accountProblemEmail,
    CloudProblem.weakPassword => l10n.accountProblemPassword,
    CloudProblem.tooManyAttempts => l10n.accountProblemAttempts,
    CloudProblem.wrongCode => l10n.accountProblemCode,
    CloudProblem.signUpsClosed => l10n.accountProblemClosed,
    CloudProblem.accountFull => l10n.accountProblemFull,
    CloudProblem.sessionEnded => l10n.accountProblemSession,
    CloudProblem.otherAccount => l10n.accountProblemOther,
    CloudProblem.needsUpdate => l10n.accountProblemUpdate,
  };
}

/// How the sync of [account] stands, in one line or two.
String syncText(BuildContext context, CloudAccount account) {
  final l10n = context.l10n;
  if (account.isSyncing) return l10n.accountSyncing;
  if (account.problem case final problem?) return problemText(context, problem);
  final at = account.syncedAt?.toLocal();
  if (at == null) return l10n.accountNeverSynced;
  final clock = AppFormat.clock(
    at.hour,
    at.minute,
    use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
    am: l10n.timeAm,
    pm: l10n.timePm,
  );
  final separator = l10n.localeName == 'ar' ? '،' : ',';
  return l10n.accountSyncedAt('${shortDate(context, at)}$separator $clock');
}
