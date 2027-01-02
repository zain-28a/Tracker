// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Disciline';

  @override
  String get tabToday => 'Today';

  @override
  String get tabTrackers => 'Trackers';

  @override
  String get tabAnalytics => 'Analytics';

  @override
  String get tabSettings => 'Settings';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDone => 'Done';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionClose => 'Close';

  @override
  String get actionBack => 'Back';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get unitHourShort => 'h';

  @override
  String get unitMinuteShort => 'min';

  @override
  String get unitSecondShort => 's';

  @override
  String get accountSection => 'Account';

  @override
  String get accountTitle => 'Account and sync';

  @override
  String get accountRowSignedOut => 'Not signed in';

  @override
  String get accountRowSignedOutHint => 'Sign in to have your records on all your devices';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountSignUp => 'Create account';

  @override
  String get accountEmail => 'Email';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountPasswordHint => 'At least 10 characters';

  @override
  String get accountPasswordShow => 'Show password';

  @override
  String get accountPasswordHide => 'Hide password';

  @override
  String get accountWorking => 'One moment';

  @override
  String get accountIntro =>
      'Your records stay on this device and work without a connection. With an account they are also kept in the cloud and are the same on all your devices.';

  @override
  String get accountMergeNote =>
      'The records on this device are added to the account. Nothing is lost.';

  @override
  String accountConfirm(String email) {
    return 'We sent a link to $email. Open it, then sign in here.';
  }

  @override
  String get accountSignedInAs => 'Signed in as';

  @override
  String get accountStatus => 'Sync';

  @override
  String get accountSyncing => 'Syncing';

  @override
  String accountSyncedAt(String time) {
    return 'Last synced: $time';
  }

  @override
  String get accountNeverSynced => 'Not synced yet';

  @override
  String get accountSyncNow => 'Sync now';

  @override
  String get accountSyncNowHint => 'The app also syncs by itself after every change';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignOutHint => 'Your records stay on this device';

  @override
  String get accountAddHere => 'Add to this account';

  @override
  String get accountProblemOffline =>
      'No connection. Your changes are saved here and are sent later.';

  @override
  String get accountProblemOfflineForm => 'No connection. Check your internet and try again.';

  @override
  String get accountProblemService => 'The service did not answer as expected. Try again later.';

  @override
  String get accountProblemCredentials => 'The email or the password is wrong.';

  @override
  String get accountProblemUnconfirmed => 'Open the link in the email we sent you first.';

  @override
  String get accountProblemTaken => 'This email already has an account. Sign in instead.';

  @override
  String get accountProblemEmail => 'Enter a valid email address.';

  @override
  String get accountProblemPassword => 'Choose a longer or less common password.';

  @override
  String get accountProblemAttempts => 'Too many attempts. Wait a few minutes and try again.';

  @override
  String get accountProblemSession => 'You have been signed out. Sign in again to go on syncing.';

  @override
  String get accountProblemOther =>
      'The records on this device belong to another account. Add them to this one too, or sign out.';

  @override
  String get accountProblemUpdate =>
      'Another device uses a newer version. Update the app here to go on syncing.';

  @override
  String get accountForgot => 'Forgot your password?';

  @override
  String get accountResetIntro =>
      'We send a code to your email. With it you choose a new password. Your other devices are signed out.';

  @override
  String get accountResetSend => 'Send the code';

  @override
  String accountResetSent(String email) {
    return 'If $email has an account, the code is on its way. Enter it here with your new password.';
  }

  @override
  String get accountResetCode => 'Code from the email';

  @override
  String get accountNewPassword => 'New password';

  @override
  String get accountResetSave => 'Save and sign in';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteIntro =>
      'This deletes your account and everything it holds in the cloud, for good. The records on this device stay, and so do those on your other devices, but they are no longer synced.';

  @override
  String get accountDeletePassword => 'Your password, to confirm';

  @override
  String get accountDeleted => 'The account is deleted. Your records are still on this device.';

  @override
  String get accountProblemPasswordEmpty => 'Enter your password.';

  @override
  String get accountProblemPasswordWrong => 'The password is wrong.';

  @override
  String get accountProblemCode =>
      'The code is wrong or too old. Check it, or have a new one sent.';

  @override
  String get accountProblemClosed => 'New accounts are not open at the moment.';

  @override
  String get accountProblemFull => 'The account is full. New changes stay on this device.';

  @override
  String get agendaNew => 'New appointment';

  @override
  String get agendaEdit => 'Edit appointment';

  @override
  String get agendaDelete => 'Delete appointment';

  @override
  String get agendaGone => 'This appointment no longer exists.';

  @override
  String get agendaSaveFailed => 'The appointment could not be saved. Try again.';

  @override
  String get agendaTitle => 'Title';

  @override
  String get agendaTitleHint => 'What is it?';

  @override
  String get agendaTitleMissing => 'Write a title.';

  @override
  String get agendaEndsBeforeStart => 'It ends before it starts.';

  @override
  String get agendaNeverHappens => 'With this repetition it never takes place.';

  @override
  String get agendaWhen => 'When';

  @override
  String get agendaAllDay => 'All day';

  @override
  String agendaAllDayUntil(String day) {
    return 'All day, until $day';
  }

  @override
  String get agendaStarts => 'Starts';

  @override
  String get agendaEnds => 'Ends';

  @override
  String agendaFirstOn(String day) {
    return 'The first one is on $day.';
  }

  @override
  String get agendaDetails => 'Details';

  @override
  String get agendaPlace => 'Place';

  @override
  String get agendaNote => 'Note';

  @override
  String get agendaNow => 'Now';

  @override
  String get agendaToday => 'Appointments';

  @override
  String get agendaChangeRepeating => 'This appointment repeats. Change which?';

  @override
  String get agendaDeleteRepeating => 'This appointment repeats. Delete which?';

  @override
  String agendaAddedToast(String title) {
    return 'Added: $title';
  }

  @override
  String agendaAddedOnToast(String day, String title) {
    return 'Added for $day: $title';
  }

  @override
  String agendaSavedToast(String title) {
    return 'Saved: $title';
  }

  @override
  String agendaDeletedToast(String title) {
    return 'Deleted: $title';
  }

  @override
  String get analyticsPeriodDay => 'Day';

  @override
  String get analyticsPeriodWeek => 'Week';

  @override
  String get analyticsPeriodMonth => 'Month';

  @override
  String get analyticsPeriodYear => 'Year';

  @override
  String analyticsCurrentPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'Today',
      'week': 'This week',
      'month': 'This month',
      'other': 'This year',
    });
    return '$_temp0';
  }

  @override
  String analyticsBackToCurrent(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'Back to today',
      'week': 'Back to this week',
      'month': 'Back to this month',
      'other': 'Back to this year',
    });
    return '$_temp0';
  }

  @override
  String analyticsPreviousPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'Previous day',
      'week': 'Previous week',
      'month': 'Previous month',
      'other': 'Previous year',
    });
    return '$_temp0';
  }

  @override
  String analyticsNextPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'Next day',
      'week': 'Next week',
      'month': 'Next month',
      'other': 'Next year',
    });
    return '$_temp0';
  }

  @override
  String analyticsDateRange(String first, String last) {
    return '$first – $last';
  }

  @override
  String analyticsFieldValue(String field, String value) {
    return '$field: $value';
  }

  @override
  String get analyticsOverall => 'Overall adherence';

  @override
  String analyticsPercentValue(String percent) {
    return '$percent%';
  }

  @override
  String get analyticsPercentSign => '%';

  @override
  String analyticsChange(String period, String change) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': '$change vs the day before',
      'week': '$change vs the week before',
      'month': '$change vs the month before',
      'other': '$change vs the year before',
    });
    return '$_temp0';
  }

  @override
  String analyticsNoChange(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'Same as the day before',
      'week': 'Same as the week before',
      'month': 'Same as the month before',
      'other': 'Same as the year before',
    });
    return '$_temp0';
  }

  @override
  String analyticsOverallChart(String range, String percent) {
    return 'Adherence, $range: $percent% overall.';
  }

  @override
  String analyticsDayChart(String date, String first, String last) {
    return 'How adherence moved on $date, from $first% to $last%.';
  }

  @override
  String get analyticsNothingScheduled => 'No goals were scheduled in this period.';

  @override
  String get analyticsNoGoals => 'Set a goal on a tracker to see your adherence here.';

  @override
  String get analyticsEmpty => 'Your analytics start with your first tracker.';

  @override
  String get analyticsCreateTracker => 'Create a tracker';

  @override
  String get analyticsBreakdown => 'By category';

  @override
  String get analyticsBreakdownTrackers => 'By tracker';

  @override
  String get analyticsNoCategory => 'No category';

  @override
  String get analyticsListSeparator => ', ';

  @override
  String get analyticsArchived => 'Archived';

  @override
  String analyticsTrackerDays(int met, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total days',
      one: '1 day',
    );
    return 'Met on $met of $_temp0';
  }

  @override
  String analyticsNoGoal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'no entries',
    );
    return 'No goal, $_temp0';
  }

  @override
  String get analyticsNoScheduledDays => 'No scheduled days';

  @override
  String get analyticsExpandHint => 'Show trackers';

  @override
  String get analyticsCollapseHint => 'Hide trackers';

  @override
  String analyticsSummaryAllMetInDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You met all $count goals.',
      two: 'You met both goals.',
    );
    return '$_temp0';
  }

  @override
  String get analyticsSummaryAllMet => 'You met every goal on every scheduled day.';

  @override
  String analyticsSummaryMoreTime(String period, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'You logged $amount more for $name than the week before.',
      'month': 'You logged $amount more for $name than the month before.',
      'other': 'You logged $amount more for $name than the year before.',
    });
    return '$_temp0';
  }

  @override
  String analyticsSummaryImproved(String period, String name, int points) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'Adherence to $name rose by $points points from the week before.',
      'month': 'Adherence to $name rose by $points points from the month before.',
      'other': 'Adherence to $name rose by $points points from the year before.',
    });
    return '$_temp0';
  }

  @override
  String analyticsSummaryWithinLimit(String name, int met, int total) {
    return 'You kept $name within its limit on $met of $total days.';
  }

  @override
  String analyticsSummaryBestDay(String day, int percent) {
    return 'Your best day was $day, at $percent%.';
  }

  @override
  String analyticsSummaryStrongest(String name, int percent) {
    return '$name was your most consistent tracker, at $percent%.';
  }

  @override
  String get analyticsTotalTime => 'Total time';

  @override
  String get analyticsTotal => 'Total';

  @override
  String get analyticsAverage => 'Average';

  @override
  String get analyticsAverageTime => 'Average time';

  @override
  String get analyticsDaysDone => 'Days done';

  @override
  String get analyticsEntryCount => 'Entries';

  @override
  String get analyticsDailyAverage => 'Average per logged day';

  @override
  String get analyticsAverageStart => 'Average start';

  @override
  String get analyticsAverageEnd => 'Average end';

  @override
  String get analyticsStartSpread => 'Start varies by';

  @override
  String get analyticsEndSpread => 'End varies by';

  @override
  String get analyticsTimeSpread => 'Time varies by';

  @override
  String get analyticsRateCaption => 'Last 30 days';

  @override
  String analyticsRateOf(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total days',
      one: '1 day',
    );
    return 'of $_temp0';
  }

  @override
  String get analyticsCurrentStreak => 'Current streak';

  @override
  String get analyticsLongestStreak => 'Longest streak';

  @override
  String analyticsDayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'days', one: 'day');
    return '$_temp0';
  }

  @override
  String analyticsOutOf(int max) {
    return '/ $max';
  }

  @override
  String get analyticsNothingLogged => 'Nothing was logged in this period.';

  @override
  String get analyticsDone => 'Done';

  @override
  String get analyticsNotDone => 'Not done';

  @override
  String get analyticsSkipped => 'Skipped day';

  @override
  String get analyticsOptions => 'Choices';

  @override
  String analyticsTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      two: 'twice',
      one: 'once',
    );
    return '$_temp0';
  }

  @override
  String analyticsHeatmap(String year) {
    return 'Year $year';
  }

  @override
  String analyticsHeatmapLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days logged',
      one: '1 day logged',
    );
    return 'Calendar of $year: $_temp0.';
  }

  @override
  String get analyticsLess => 'Less';

  @override
  String get analyticsMore => 'More';

  @override
  String analyticsEntriesOf(String date) {
    return 'Entries, $date';
  }

  @override
  String get analyticsNoEntriesHere => 'Nothing was logged here.';

  @override
  String get analyticsShowAll => 'Show all';

  @override
  String get analyticsShowMore => 'Show more';

  @override
  String analyticsTrackerChart(String name, String range, String value) {
    return '$name, $range: $value.';
  }

  @override
  String get analyticsTrackerGone => 'This tracker no longer exists.';

  @override
  String get arrangeTitle => 'Arrange';

  @override
  String get arrangeHint => 'Drag to reorder. Tap the eye to hide or show.';

  @override
  String get arrangeDone => 'Done';

  @override
  String get arrangeButton => 'Arrange sections';

  @override
  String get arrangeHidden => 'Hidden';

  @override
  String get arrangeAllHidden => 'Every section is hidden.';

  @override
  String arrangeHide(String name) {
    return 'Hide $name';
  }

  @override
  String arrangeShow(String name) {
    return 'Show $name';
  }

  @override
  String get arrangeMoveUp => 'Move up';

  @override
  String get arrangeMoveDown => 'Move down';

  @override
  String get arrangeDayStrip => 'Day line';

  @override
  String get arrangeAdherence => 'Adherence';

  @override
  String get arrangeTimers => 'Running timers';

  @override
  String get arrangePlan => 'Plan for today';

  @override
  String get arrangeTrackers => 'Trackers';

  @override
  String get arrangeAppointments => 'Appointments';

  @override
  String get arrangeQuickNote => 'Quick note';

  @override
  String get arrangeSummary => 'Summary sentence';

  @override
  String get arrangeBreakdown => 'Categories and trackers';

  @override
  String get arrangeInsights => 'Reports and insights';

  @override
  String get arrangeTabSections => 'Sections';

  @override
  String get arrangeTrackersHint => 'Drag to reorder. The Library follows the same order.';

  @override
  String get autoFillTitle => 'Fill automatically';

  @override
  String get autoFillScreenTime => 'From screen time';

  @override
  String get autoFillScreenTimeHint => 'How long you used apps on this phone, every day';

  @override
  String get autoFillSleep => 'From your watch’s sleep';

  @override
  String get autoFillSleepHint => 'The sleep your watch sends to Health Connect';

  @override
  String get autoFillPrivacyScreenTime =>
      'The daily total becomes an ordinary entry of this tracker: it is saved, exported, and synced with your account if you have one. App names are never saved. What you log yourself always comes first.';

  @override
  String get autoFillPrivacySleep =>
      'Your sleep becomes an ordinary entry of this tracker: it is saved, exported, and synced with your account if you have one. What you log yourself always comes first.';

  @override
  String autoFillOfferScreenTime(String name) {
    return '“$name” can count your phone time by itself';
  }

  @override
  String autoFillOfferSleep(String name) {
    return '“$name” can take your sleep from your watch by itself';
  }

  @override
  String get autoFillTurnOn => 'Fill automatically';

  @override
  String get autoFillNotNow => 'Not now';

  @override
  String autoFillStopped(String name) {
    return '“$name” is not filling automatically';
  }

  @override
  String get autoFillOffScreenTime => 'Reading screen time is off on this device.';

  @override
  String get autoFillOffSleep => 'Reading from Health Connect is off on this device.';

  @override
  String get autoFillTurnReadingOn => 'Turn on';

  @override
  String get autoFillElsewhere => 'Your Android phone fills this tracker. This device cannot.';

  @override
  String get autoFillEmptyScreenTime =>
      'Android has not recorded any app use yet. Use the phone for a while, then come back.';

  @override
  String get autoFillEmptySleep =>
      'Health Connect is connected, but it holds no sleep from the last 4 weeks. In Mi Fitness, turn on syncing to Health Connect and allow sleep. Then open Health Connect and check that your sleep shows there.';

  @override
  String get autoFillReadyScreenTime => 'It is updated every time you open the app.';

  @override
  String get autoFillReadySleep =>
      'It is updated every time you open the app. A sleep counts for the day it began on.';

  @override
  String get autoFillFailed => 'The values were read but could not be saved.';

  @override
  String get autoFillEntry => 'Filled automatically';

  @override
  String get entryPreviousDay => 'Previous day';

  @override
  String get entryNextDay => 'Next day';

  @override
  String get entryPickDay => 'Choose a day';

  @override
  String get entryToday => 'Today';

  @override
  String get entryYesterday => 'Yesterday';

  @override
  String get entryPreviousMonth => 'Previous month';

  @override
  String get entryNextMonth => 'Next month';

  @override
  String entryDayLogged(String day) {
    return '$day, has entries';
  }

  @override
  String entryDaySkipped(String day) {
    return '$day, skipped';
  }

  @override
  String get entryTotal => 'Total';

  @override
  String get entryAverage => 'Average';

  @override
  String get entryLatestTime => 'Time';

  @override
  String get entryCount => 'Entries';

  @override
  String get entryStatus => 'Status';

  @override
  String get entryDone => 'Done';

  @override
  String get entryNotDone => 'Not done';

  @override
  String get entryNothingYet => 'Nothing yet';

  @override
  String entryGoalAtLeast(String value) {
    return 'Goal: $value';
  }

  @override
  String entryGoalAtMost(String value) {
    return 'Limit: $value';
  }

  @override
  String entryGoalBetween(String lower, String upper) {
    return 'Goal: $lower to $upper';
  }

  @override
  String entryGoalAfter(String time) {
    return 'Goal: $time or later';
  }

  @override
  String entryGoalBefore(String time) {
    return 'Goal: $time or earlier';
  }

  @override
  String get entryListTitle => 'Entries';

  @override
  String get entryEditing => 'Editing an entry';

  @override
  String entryEditRow(String value) {
    return 'Edit entry: $value';
  }

  @override
  String get entrySaveChanges => 'Save changes';

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String get entrySkipDay => 'Skip this day';

  @override
  String get entrySkippedNote => 'This day is skipped and does not count.';

  @override
  String get entryUndoSkip => 'Undo skip';

  @override
  String get entryAddValue => 'Add';

  @override
  String entryClearValue(String field) {
    return 'Clear $field';
  }

  @override
  String get entryYes => 'Yes';

  @override
  String get entryNo => 'No';

  @override
  String get entryStart => 'Start';

  @override
  String get entryEnd => 'End';

  @override
  String get entryHours => 'Hours';

  @override
  String get entryMinutes => 'Minutes';

  @override
  String get entryPeriod => 'AM or PM';

  @override
  String get entryWheels => 'Wheels';

  @override
  String get entryKeypad => 'Keypad';

  @override
  String get entryPadDelete => 'Delete digit';

  @override
  String get entryPadPoint => 'Decimal point';

  @override
  String entryIncrease(String field) {
    return 'Increase $field';
  }

  @override
  String entryDecrease(String field) {
    return 'Decrease $field';
  }

  @override
  String entryTypeNumber(String field) {
    return 'Type $field';
  }

  @override
  String get entryRangeAhead => 'This time has not come yet. Choose an earlier time or day.';

  @override
  String get entryRangeEmpty => 'The start and end are the same.';

  @override
  String entryRatingOf(int value, int max) {
    return '$value of $max';
  }

  @override
  String get entryTextHint => 'Write here';

  @override
  String get entryTimerStart => 'Start timer';

  @override
  String get entryTimerRunning => 'Timer running';

  @override
  String get entryTimerPaused => 'Timer paused';

  @override
  String entryTimerStartedAt(String time) {
    return 'Started at $time';
  }

  @override
  String entryTimerPausedAt(String time) {
    return 'Paused at $time';
  }

  @override
  String get entryTimerPause => 'Pause';

  @override
  String get entryTimerResume => 'Resume';

  @override
  String get entryTimerFinish => 'Hold to finish';

  @override
  String get entryTimerKeepHolding => 'Keep holding to finish';

  @override
  String get entryTimerFinishAction => 'Finish the timer';

  @override
  String get entryTimerDiscard => 'Discard';

  @override
  String get entryTimerDiscarded => 'Timer discarded';

  @override
  String entryTimerLogged(String duration, String tracker) {
    return 'Logged $duration to $tracker';
  }

  @override
  String get entryTimerReplaceTitle => 'This day has an entry';

  @override
  String entryTimerReplaceNote(String tracker, String value) {
    return '$tracker keeps one entry per day, now $value. A finished timer replaces it.';
  }

  @override
  String entryTimerWillReplace(String value) {
    return 'This day already has $value. Finishing replaces it.';
  }

  @override
  String get entryTimerStartAnyway => 'Start anyway';

  @override
  String get entryAddTitle => 'Quick add';

  @override
  String get entryAddCaption => 'Log to a tracker';

  @override
  String get entryAddSearch => 'Search trackers';

  @override
  String get entryAddNoMatch => 'No tracker has this name.';

  @override
  String get entryAddEmpty => 'Create a tracker to start logging.';

  @override
  String get entryAddNewTracker => 'New tracker';

  @override
  String entryAddLogTo(String tracker) {
    return 'Log to $tracker';
  }

  @override
  String entryAddLogToDone(String tracker) {
    return 'Log to $tracker, done today';
  }

  @override
  String entryAddLogToTiming(String tracker) {
    return 'Log to $tracker, timer live';
  }

  @override
  String get healthTitle => 'Sleep and heart rate';

  @override
  String get healthSleep => 'Sleep';

  @override
  String get healthHeart => 'Heart rate';

  @override
  String get healthSwitch => 'Read from Health Connect';

  @override
  String get healthSwitchHint => 'Data from your watch';

  @override
  String get healthExplanation =>
      'Disciline only reads sleep and heart rate from Health Connect, to show them to you under Analytics. It writes nothing there, and this data stays on your device: it is not saved, exported or synced, except the sleep of a tracker that you set to fill from your watch. For a Redmi watch, turn on syncing to Health Connect in Mi Fitness. To withdraw the permission, open Health Connect.';

  @override
  String get healthConnected => 'Connected.';

  @override
  String get healthUnavailable => 'Health Connect cannot be used on this device.';

  @override
  String get healthNeedsInstall => 'Health Connect needs to be installed or updated first.';

  @override
  String get healthNeedsPermission =>
      'Reading is not allowed. If no permission screen appears, open Health Connect and allow Disciline there.';

  @override
  String get healthRefused =>
      'Reading is still not allowed, and Android may not ask again. Open Health Connect, choose Disciline under app permissions, and allow reading sleep and heart rate.';

  @override
  String get healthOpenSettings => 'Open Health Connect';

  @override
  String get healthFailed => 'The data could not be read.';

  @override
  String get healthSleepDenied => 'Reading sleep is not allowed.';

  @override
  String get healthHeartDenied => 'Reading heart rate is not allowed.';

  @override
  String get healthAllow => 'Allow reading';

  @override
  String get healthInstall => 'Install or update';

  @override
  String get healthRetry => 'Try again';

  @override
  String get healthNoSleep => 'No sleep recorded in the last 7 days.';

  @override
  String get healthNoHeart => 'No heart rate recorded in the last 7 days.';

  @override
  String get healthNoData => 'No data';

  @override
  String get healthSleepChart => 'Time asleep over the last 7 days';

  @override
  String get healthHeartChart => 'Average heart rate over the last 7 days';

  @override
  String get healthDayNote =>
      'A sleep counts for the day it began on. A day starts at the hour set in Settings.';

  @override
  String healthSleepOn(String day) {
    return 'Sleep · $day';
  }

  @override
  String healthHeartOn(String day) {
    return 'Average heart rate · $day';
  }

  @override
  String healthRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get healthJoin => ', ';

  @override
  String healthBpm(String value) {
    return '$value bpm';
  }

  @override
  String healthMinMax(String min, String max) {
    return 'Lowest $min · highest $max';
  }

  @override
  String get insightsTitle => 'Beyond this period';

  @override
  String get insightsTrend => 'Trend';

  @override
  String get insightsRhythm => 'Rhythm';

  @override
  String get insightsRecords => 'Records';

  @override
  String get insightsRelations => 'Relations';

  @override
  String get insightsRelation => 'Relation';

  @override
  String get insightsCompare => 'Compare';

  @override
  String get insightsCompareLine => 'Any two periods beside each other';

  @override
  String get insightsTasks => 'Tasks';

  @override
  String get insightsLater => 'Needs a few more weeks';

  @override
  String get insightsRising => 'Rising';

  @override
  String get insightsFalling => 'Falling';

  @override
  String get insightsSteady => 'Steady';

  @override
  String get insightsEven => 'Much the same every day';

  @override
  String insightsHardest(String day) {
    return '$day is the hardest';
  }

  @override
  String insightsStrongest(String day) {
    return '$day is the strongest';
  }

  @override
  String insightsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String insightsShareOfDays(String percent) {
    return '$percent of days';
  }

  @override
  String insightsLastWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The last $count weeks',
      one: 'The last week',
    );
    return '$_temp0';
  }

  @override
  String get insightsSlight => 'slight';

  @override
  String get insightsClear => 'clear';

  @override
  String get insightsStrong => 'strong';

  @override
  String get insightsNoRecords =>
      'Records appear once there is something to compare with: about a week of entries.';

  @override
  String get insightsRecordsNote =>
      'Of equal days, the first one holds the record. Amounts in an older unit are not counted.';

  @override
  String get insightsBestDay => 'Best day';

  @override
  String get insightsLowestDay => 'Lowest day';

  @override
  String get insightsBestWeek => 'Best week';

  @override
  String get insightsLongestRun => 'Longest run';

  @override
  String get insightsLongestSession => 'Longest session';

  @override
  String insightsTimesInARow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in a row',
      one: 'Once',
    );
    return '$_temp0';
  }

  @override
  String get insightsEverything => 'Everything';

  @override
  String get insightsWeekdays => 'Days of the week';

  @override
  String get insightsWeekdaysLater =>
      'After three weeks, the days of the week can be compared here.';

  @override
  String get insightsNoWeekday => 'No day of the week truly stands out.';

  @override
  String insightsWeekdayWeak(String day, String value, String rest) {
    return '$day stands out as the lowest: $value, where other days average $rest.';
  }

  @override
  String insightsWeekdayStrong(String day, String value, String rest) {
    return '$day stands out as the highest: $value, where other days average $rest.';
  }

  @override
  String get insightsHoursOf => 'Hours of the day';

  @override
  String get insightsHoursLogged => 'When you log';

  @override
  String get insightsHoursLater => 'Ten entries over a week are enough to see the hours here.';

  @override
  String get insightsNoHour => 'It is spread over the day, with no hours that stand out.';

  @override
  String insightsPeak(String percent, String hours) {
    return '$percent falls in $hours.';
  }

  @override
  String get insightsLoggedNote =>
      'This is when entries were logged, which is not always when it was done.';

  @override
  String insightsNoRelations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nothing certain yet. Two trackers are compared once they share $count days, and only what is unlikely to be chance is shown.',
    );
    return '$_temp0';
  }

  @override
  String get insightsNotACause =>
      'Two things that move together are not proof that one causes the other. Something else may move both.';

  @override
  String insightsPair(String first, String second) {
    return '$first and $second';
  }

  @override
  String insightsPairNext(String first, String second) {
    return '$first, and $second the day after';
  }

  @override
  String insightsLink(int count, String strength) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A $strength link over $count days',
      one: 'A $strength link over 1 day',
    );
    return '$_temp0';
  }

  @override
  String get insightsOtherDays => 'On the other days';

  @override
  String insightsWithMore(String name) {
    return 'On days with more $name';
  }

  @override
  String insightsWithDone(String name) {
    return 'On days with $name done';
  }

  @override
  String insightsWithLater(String name) {
    return 'On days with a later $name';
  }

  @override
  String insightsAfterMore(String name) {
    return 'After days with more $name';
  }

  @override
  String insightsAfterDone(String name) {
    return 'After days with $name done';
  }

  @override
  String insightsAfterLater(String name) {
    return 'After days with a later $name';
  }

  @override
  String get insightsDaysBehind => 'The days behind it';

  @override
  String get insightsRelationGone => 'The latest entries no longer support this relation.';

  @override
  String insightsRelationHow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Read from the last $count days. Days with nothing logged at all are left out, and so is what both owe to rising or falling over the months.',
    );
    return '$_temp0';
  }

  @override
  String get insightsWeekByWeek => 'Adherence, week by week';

  @override
  String insightsTrendLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A direction is named after $count weeks.',
    );
    return '$_temp0';
  }

  @override
  String insightsTrendUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rising, by about $count points over these weeks.',
      one: 'Rising, by about 1 point over these weeks.',
    );
    return '$_temp0';
  }

  @override
  String insightsTrendDown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Falling, by about $count points over these weeks.',
      one: 'Falling, by about 1 point over these weeks.',
    );
    return '$_temp0';
  }

  @override
  String get insightsTrendSteady => 'Weeks go up and down, with no clear direction.';

  @override
  String get insightsRunning => 'Running now';

  @override
  String insightsSince(String day) {
    return 'Since $day';
  }

  @override
  String get insightsReturning => 'Back after a miss';

  @override
  String get insightsReturningNote => 'How often the goal was met again at the very next chance.';

  @override
  String insightsReturned(int part, int whole) {
    return '$part of $whole times at the next chance';
  }

  @override
  String get insightsReturnDays => 'The days you came back';

  @override
  String get insightsFirstPeriod => 'First period';

  @override
  String get insightsSecondPeriod => 'Second period';

  @override
  String get insightsAnyDays => 'Any days';

  @override
  String get insightsPickStart => 'Choose the first day';

  @override
  String get insightsPickEnd => 'Choose the last day';

  @override
  String get insightsOtherLength =>
      'The two periods are not equally long, so compare averages rather than totals.';

  @override
  String get insightsGoalChanged => '* The goal or its days changed between the two periods.';

  @override
  String insightsPoints(int count, String change) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$change points',
      one: '$change point',
    );
    return '$_temp0';
  }

  @override
  String get insightsNoChange => 'No change';

  @override
  String get insightsGoalsMet => 'Goals met';

  @override
  String get insightsTasksOnDay => 'Tasks on their day';

  @override
  String get insightsPerDay => 'On a logged day';

  @override
  String get insightsTasksApart =>
      'Tasks are counted on their own and do not enter overall adherence.';

  @override
  String get insightsOnTheDay => 'Finished on the day it was planned for';

  @override
  String insightsOfPlanned(int part, int whole) {
    return '$part of $whole';
  }

  @override
  String insightsOfCount(int whole) {
    return 'of $whole';
  }

  @override
  String get insightsNoPlan => 'No tasks were planned in this period.';

  @override
  String get insightsDeadlinesKept => 'Deadlines kept';

  @override
  String get insightsDeadlinesMissed => 'Deadlines missed';

  @override
  String get insightsTimesEstimate => 'Actual over estimate';

  @override
  String get insightsEstimatesFit => 'The typical task takes about as long as you expect.';

  @override
  String insightsEstimatesShort(String percent) {
    return 'The typical task takes $percent% longer than you expect.';
  }

  @override
  String insightsEstimatesLong(String percent) {
    return 'The typical task takes $percent% less time than you expect.';
  }

  @override
  String get insightsEstimated => 'Actual time and estimate';

  @override
  String insightsActualOf(String actual, String estimate) {
    return '$actual / $estimate';
  }

  @override
  String get insightsSlipped => 'Not finished on the day';

  @override
  String get insightsFinished => 'All finished tasks';

  @override
  String insightsTaskDone(String day) {
    return 'Done $day';
  }

  @override
  String insightsTaskDue(String day) {
    return 'Due $day';
  }

  @override
  String get introDayTitle => 'Your day on one line';

  @override
  String get introDayBody =>
      'What you did and what you planned, side by side, from morning to night.';

  @override
  String get introTrackTitle => 'Track what you choose';

  @override
  String get introTrackBody =>
      'Nothing is set up for you. Create your own trackers with their fields and goals.';

  @override
  String get introOwnTitle => 'It stays with you';

  @override
  String get introOwnBody =>
      'Everything is kept on this device, and you can export a copy at any time.';

  @override
  String get introExampleStudy => 'Study';

  @override
  String get introExampleWater => 'Water';

  @override
  String get introExampleSport => 'Exercise';

  @override
  String get introSkip => 'Skip';

  @override
  String get introNext => 'Next';

  @override
  String get introStart => 'Get started';

  @override
  String introPage(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get libraryTasks => 'Tasks';

  @override
  String get libraryNotes => 'Notes';

  @override
  String get notesNew => 'New note';

  @override
  String get notesNewDrawing => 'New drawing';

  @override
  String get notesUntitled => 'Untitled note';

  @override
  String get notesUntitledDrawing => 'Drawing';

  @override
  String get notesGone => 'This note no longer exists.';

  @override
  String get notesTitle => 'Title';

  @override
  String get notesText => 'Text';

  @override
  String get notesTextHint => 'Write a note';

  @override
  String get notesMore => 'More';

  @override
  String get notesRedo => 'Redo';

  @override
  String notesTick(String text) {
    return 'Mark as done: $text';
  }

  @override
  String get notesChecklist => 'Checklist';

  @override
  String get notesHeading => 'Heading';

  @override
  String get notesBold => 'Bold';

  @override
  String get notesItalic => 'Italic';

  @override
  String get notesUnderline => 'Underline';

  @override
  String get notesHighlight => 'Highlight';

  @override
  String get notesBullets => 'Bulleted list';

  @override
  String get notesNumbers => 'Numbered list';

  @override
  String get notesMakeTask => 'Make a task of this line';

  @override
  String notesTaskMade(String title) {
    return 'Added to tasks: $title';
  }

  @override
  String get notesDraw => 'Draw';

  @override
  String get notesType => 'Type';

  @override
  String get notesPen => 'Pen';

  @override
  String get notesHighlighter => 'Highlighter';

  @override
  String get notesEraser => 'Eraser';

  @override
  String get notesLasso => 'Select ink';

  @override
  String get notesLassoHint => 'Circle the ink to select it';

  @override
  String get notesCopy => 'Copy';

  @override
  String get notesCut => 'Cut';

  @override
  String get notesPaste => 'Paste';

  @override
  String get notesSelectAllText => 'Select all';

  @override
  String get notesThin => 'Thin';

  @override
  String get notesMedium => 'Medium';

  @override
  String get notesThick => 'Thick';

  @override
  String notesInkColor(String number) {
    return 'Color $number';
  }

  @override
  String get notesEraseParts => 'Part';

  @override
  String get notesEraseStrokes => 'Whole line';

  @override
  String get notesFingerDraws => 'Draw with a finger';

  @override
  String get notesDrawing => 'Drawing area';

  @override
  String get notesDrawingUnreadable =>
      'This drawing was made with a newer version of the app. It is kept as it is.';

  @override
  String get notesPicture => 'Picture';

  @override
  String get notesPictureMissing => 'This picture is not on this device';

  @override
  String get notesPictureInsert => 'Add pictures';

  @override
  String get notesPictureRetry => 'Choose again';

  @override
  String get notesPictureUp => 'Move up';

  @override
  String get notesPictureDown => 'Move down';

  @override
  String notesPictureFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pictures could not be added',
      one: 'One picture could not be added',
    );
    return '$_temp0';
  }

  @override
  String get notesWholePage => 'Whole page';

  @override
  String get notesClearDrawing => 'Clear the drawing';

  @override
  String get notesPaper => 'Paper';

  @override
  String get notesPaperDark => 'Black';

  @override
  String get notesPaperLight => 'White';

  @override
  String get notesPaperBlank => 'Blank';

  @override
  String get notesPaperRuled => 'Lines';

  @override
  String get notesPaperGrid => 'Squares';

  @override
  String get notesPaperDotted => 'Dots';

  @override
  String get notesSearch => 'Search';

  @override
  String get notesSearchClear => 'Clear the search';

  @override
  String get notesView => 'View';

  @override
  String get notesViewSheets => 'Sheets';

  @override
  String get notesViewRows => 'List';

  @override
  String get notesSort => 'Sort by';

  @override
  String get notesSortEdited => 'Edited';

  @override
  String get notesSortCreated => 'Created';

  @override
  String get notesSortTitle => 'Title';

  @override
  String get notesShelfArchive => 'Archive';

  @override
  String get notesShelfDeleted => 'Recently deleted';

  @override
  String get notesEmpty => 'No notes yet. Write or draw the first one.';

  @override
  String get notesEmptyFolder => 'This folder is empty.';

  @override
  String get notesEmptySearch => 'No note matches the search.';

  @override
  String get notesEmptyArchive => 'The archive is empty.';

  @override
  String get notesEmptyDeleted => 'Nothing was deleted in the last 30 days.';

  @override
  String get notesFolders => 'Folders';

  @override
  String get notesFoldersEmpty => 'No folders yet.';

  @override
  String get notesFolderAll => 'All';

  @override
  String get notesFolderNone => 'No folder';

  @override
  String get notesFolderNew => 'New folder';

  @override
  String get notesFolderName => 'Folder name';

  @override
  String get notesFolderNameMissing => 'Write a name.';

  @override
  String get notesFolderRename => 'Rename folder';

  @override
  String notesFolderEditNamed(String name) {
    return 'Edit the folder $name';
  }

  @override
  String get notesFolderDelete => 'Delete folder, keep its notes';

  @override
  String notesFolderDeletedToast(String name) {
    return 'Deleted the folder $name';
  }

  @override
  String notesFolderCount(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$name, $_temp0';
  }

  @override
  String get notesMoveToFolder => 'Move to folder';

  @override
  String get notesActions => 'Actions';

  @override
  String get notesSelect => 'Select';

  @override
  String get notesSelectSeveral => 'Select several';

  @override
  String get notesSelectAll => 'All';

  @override
  String notesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
      zero: 'None selected',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectionClose => 'End the selection';

  @override
  String get notesPin => 'Pin to the top';

  @override
  String get notesUnpin => 'Unpin';

  @override
  String notesTilePinned(String title, String when) {
    return '$title, pinned, $when';
  }

  @override
  String get notesArchive => 'Archive';

  @override
  String get notesUnarchive => 'Take out of the archive';

  @override
  String get notesColor => 'Color';

  @override
  String get notesColorNone => 'No color';

  @override
  String get notesTags => 'Tags';

  @override
  String get notesSavePicture => 'Save as a picture';

  @override
  String get notesSavePdf => 'Save as PDF';

  @override
  String get notesSaveFailed => 'The file could not be saved';

  @override
  String get notesTryAgain => 'Try again';

  @override
  String get notesLinkedHere => 'Linked notes';

  @override
  String get notesLink => 'Link to';

  @override
  String get notesLinkDay => 'A day';

  @override
  String get notesUnlinkDay => 'Remove the link to the day';

  @override
  String get notesLinkSearch => 'Search tasks and trackers';

  @override
  String get notesLinkNothing => 'Nothing matches the search.';

  @override
  String notesPinnedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes pinned',
      one: 'Pinned: $title',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinnedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes unpinned',
      one: 'Unpinned: $title',
    );
    return '$_temp0';
  }

  @override
  String notesArchivedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes archived',
      one: 'Archived: $title',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchivedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes taken out of the archive',
      one: 'Out of the archive: $title',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToast(int count, String title, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes moved to $folder',
      one: 'Moved $title to $folder',
    );
    return '$_temp0';
  }

  @override
  String notesMovedOutToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes moved out of their folders',
      one: 'Moved $title out of its folder',
    );
    return '$_temp0';
  }

  @override
  String notesColoredToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Color of $count notes changed',
      one: 'Color changed: $title',
    );
    return '$_temp0';
  }

  @override
  String notesTaggedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags of $count notes changed',
      one: 'Tags changed: $title',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes deleted',
      one: 'Deleted: $title',
    );
    return '$_temp0';
  }

  @override
  String notesLinkedToast(String title) {
    return 'Linked: $title';
  }

  @override
  String notesUnlinkedToast(String title) {
    return 'Link removed: $title';
  }

  @override
  String notesRestoredToast(String title) {
    return 'Restored: $title';
  }

  @override
  String get notesQuick => 'Quick note';

  @override
  String notesQuickSaved(String title) {
    return 'Saved: $title';
  }

  @override
  String notesLastEdited(String when) {
    return 'Last note, $when';
  }

  @override
  String get planningToday => 'Today';

  @override
  String get planningTomorrow => 'Tomorrow';

  @override
  String get planningYesterday => 'Yesterday';

  @override
  String get planningTodayIn => 'today';

  @override
  String get planningTomorrowIn => 'tomorrow';

  @override
  String get planningYesterdayIn => 'yesterday';

  @override
  String get planningNextWeek => 'Next week';

  @override
  String get planningNoDate => 'No date';

  @override
  String planningDayAndTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get planningTime => 'Time';

  @override
  String get planningAddTime => 'Add a time';

  @override
  String get planningRemoveTime => 'Remove the time';

  @override
  String planningNightNote(String day, String next) {
    return 'This is the night of $day, in the early hours of $next.';
  }

  @override
  String planningEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String planningEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
      one: 'Every week',
    );
    return '$_temp0';
  }

  @override
  String planningEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months',
      one: 'Every month',
    );
    return '$_temp0';
  }

  @override
  String planningEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years',
      one: 'Every year',
    );
    return '$_temp0';
  }

  @override
  String planningOnDays(String rule, String days) {
    return '$rule on $days';
  }

  @override
  String planningUntil(String rule, String day) {
    return '$rule, until $day';
  }

  @override
  String planningTimes(int count, String rule) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rule, $count times in all',
      one: '$rule, only once',
    );
    return '$_temp0';
  }

  @override
  String get planningRepeat => 'Repeat';

  @override
  String get planningRepeatNever => 'Never';

  @override
  String get planningUnitNone => 'Never';

  @override
  String get planningUnitDay => 'Day';

  @override
  String get planningUnitWeek => 'Week';

  @override
  String get planningUnitMonth => 'Month';

  @override
  String get planningUnitYear => 'Year';

  @override
  String get planningInterval => 'Interval';

  @override
  String get planningIntervalMore => 'Longer interval';

  @override
  String get planningIntervalLess => 'Shorter interval';

  @override
  String get planningEnds => 'Ends';

  @override
  String get planningEndsNever => 'Never';

  @override
  String get planningEndsOn => 'On a date';

  @override
  String get planningEndsAfter => 'After';

  @override
  String get planningCount => 'Number of times';

  @override
  String get planningCountMore => 'More times';

  @override
  String get planningCountLess => 'Fewer times';

  @override
  String get planningScopeTitle => 'Which ones?';

  @override
  String get planningScopeOne => 'Only this one';

  @override
  String get planningScopeFollowing => 'This and the following';

  @override
  String get planningScopeAll => 'All of them';

  @override
  String get quickAddField => 'Write a task or an appointment';

  @override
  String get quickAddHint => 'Physics review tomorrow 5 pm #uni';

  @override
  String get quickAddTask => 'New task';

  @override
  String get quickAddAppointment => 'New appointment';

  @override
  String get quickAddNote => 'New note';

  @override
  String get quickAddDrawing => 'New drawing';

  @override
  String get quickAddKindTask => 'Task';

  @override
  String get quickAddKindAppointment => 'Appointment';

  @override
  String get quickAddNoTitle => 'Write what it is about';

  @override
  String quickAddPlanned(String when) {
    return 'Planned: $when';
  }

  @override
  String get quickAddUnplanned => 'No day yet. It goes to the tasks not planned.';

  @override
  String get quickAddNeedsDay => 'Add a day or a time, such as “Thursday 10 am”.';

  @override
  String get quickAddWhichHalf => 'Morning or evening?';

  @override
  String get quickAddWhichHalfDeadline => 'Due in the morning or evening?';

  @override
  String quickAddUntil(String day) {
    return 'Until $day';
  }

  @override
  String get quickAddPriorityLow => 'Low priority';

  @override
  String get quickAddPriorityMedium => 'Medium priority';

  @override
  String get quickAddPriorityHigh => 'High priority';

  @override
  String get quickAddDismissHint => 'Tap one to keep its words in the title.';

  @override
  String quickAddDismiss(String meaning, String words) {
    return '$meaning. Keep “$words” in the title';
  }

  @override
  String get quickAddDetails => 'More details';

  @override
  String get remindersTitle => 'Reminder';

  @override
  String get remindersNone => 'None';

  @override
  String get remindersAtTheTime => 'At the time';

  @override
  String remindersMinutesBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes before',
      one: '1 minute before',
    );
    return '$_temp0';
  }

  @override
  String remindersHoursBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours before',
      one: '1 hour before',
    );
    return '$_temp0';
  }

  @override
  String remindersDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String remindersBefore(String duration) {
    return '$duration before';
  }

  @override
  String remindersOnTheDay(String time) {
    return 'On the day at $time';
  }

  @override
  String remindersDaysBeforeAt(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before at $time',
      one: 'The day before at $time',
    );
    return '$_temp0';
  }

  @override
  String get remindersOff => 'Notifications are off in the device’s settings.';

  @override
  String remindersDeadline(String when) {
    return 'Deadline: $when';
  }

  @override
  String get remindersChannel => 'Reminders';

  @override
  String get remindersChannelDescription =>
      'The tasks and appointments you asked to be reminded of.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsWeekly => 'Weekly';

  @override
  String get reportsMonthly => 'Monthly';

  @override
  String get reportsWeekTitle => 'The week';

  @override
  String get reportsMonthTitle => 'The month';

  @override
  String get reportsFirstComes => 'The first report is written when a week with entries has ended.';

  @override
  String get reportsNoWeeks =>
      'A report is written for each week that has ended and has entries in it.';

  @override
  String get reportsNoMonths =>
      'A report is written for each month that has ended and has entries in it.';

  @override
  String get reportsNothing => 'There is nothing to report for these days.';

  @override
  String reportsNoneFor(String dates) {
    return 'No report for $dates.';
  }

  @override
  String get reportsFind => 'Go to a date';

  @override
  String get reportsFindTitle => 'Find the report of a day';

  @override
  String get reportsHasReflection => 'with your reflection';

  @override
  String get reportsTapHint => 'Tap a sentence to see the records behind it.';

  @override
  String get reportsBehind => 'Behind this sentence';

  @override
  String get reportsActiveDays => 'Days with entries';

  @override
  String get reportsCopy => 'Copy text';

  @override
  String get reportsCopied => 'Copied';

  @override
  String get reportsSaveImage => 'Save image';

  @override
  String get reportsImageSaved => 'Saved';

  @override
  String get reportsReflection => 'Your reflection';

  @override
  String get reportsNoReflection => 'Nothing written about this week yet.';

  @override
  String get reportsWrite => 'Write';

  @override
  String get reportsReflectionDeleted => 'Reflection deleted';

  @override
  String get reviewTitle => 'Weekly review';

  @override
  String reviewStepOf(int part, int whole) {
    return 'Step $part of $whole';
  }

  @override
  String get reviewNext => 'Next';

  @override
  String get reviewFinish => 'Finish';

  @override
  String get reviewReport => 'How it went';

  @override
  String get reviewWins => 'What went well';

  @override
  String get reviewWinsNote => 'Read from your records of the week.';

  @override
  String get reviewNoWins =>
      'Nothing stands out in the records this time. What went well outside them can go into your reflection.';

  @override
  String get reviewTasks => 'What is left over';

  @override
  String get reviewTasksNote => 'Planned tasks whose day has passed. Each one needs a decision.';

  @override
  String get reviewNoTasks => 'No task is waiting for a decision.';

  @override
  String reviewDecide(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Decide on these $count tasks',
      one: 'Decide on this task',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoals => 'Goals';

  @override
  String get reviewGoalsNote => 'A change applies from tomorrow. Past days keep the goal they had.';

  @override
  String get reviewNoGoals => 'No tracker has a goal that can be adjusted here.';

  @override
  String reviewFromTomorrow(String goal) {
    return '$goal, from tomorrow';
  }

  @override
  String reviewGoalChanged(String name) {
    return 'New goal for $name, from tomorrow';
  }

  @override
  String reviewFrom(String name) {
    return '$name: from';
  }

  @override
  String reviewTo(String name) {
    return '$name: to';
  }

  @override
  String get reviewReflection => 'In your words';

  @override
  String get reviewReflectionNote => 'Kept with the report of this week.';

  @override
  String get reviewReflectionHint => 'Write as much or as little as you like';

  @override
  String get reviewPromptA => 'What do you want to remember from this week?';

  @override
  String get reviewPromptB => 'What got in the way, and what helped?';

  @override
  String get reviewPromptC => 'What would you do differently if the week started again?';

  @override
  String get reviewSaved => 'Saved as you write.';

  @override
  String get reviewPlan => 'The week ahead';

  @override
  String get reviewPlanNote => 'Add a task to a day, or leave the days as they are.';

  @override
  String get reviewNoDayYet => 'Without a day yet';

  @override
  String get reviewPickDay => 'Pick a day';

  @override
  String reviewAddTask(String day) {
    return 'Add a task on $day';
  }

  @override
  String reviewOffer(String dates) {
    return 'Weekly review, $dates';
  }

  @override
  String get reviewStart => 'Start';

  @override
  String get reviewDismiss => 'Dismiss the review';

  @override
  String get reviewDismissed => 'Review dismissed';

  @override
  String get screenTimeTitle => 'Screen time';

  @override
  String get screenTimeSwitch => 'Show screen time';

  @override
  String get screenTimeExplanation =>
      'Disciline reads from Android how long each app was on screen, to show it to you. App names are never saved, exported or sent. Only the total of each day is kept, on this device, unless you set a tracker to fill from it. Turn it on, then allow usage access for Disciline.';

  @override
  String get screenTimeLimit => 'Daily limit';

  @override
  String get screenTimeLimitHint =>
      'Going over it lowers that day’s adherence, like an upper-limit goal. A change does not affect past days.';

  @override
  String get screenTimeLimitLess => 'Shorten the limit';

  @override
  String get screenTimeLimitMore => 'Lengthen the limit';

  @override
  String get screenTimeNeedsPermission => 'Usage access is not allowed yet.';

  @override
  String get screenTimeFailed => 'Screen time could not be read.';

  @override
  String get screenTimeAllow => 'Open usage access';

  @override
  String get screenTimeRetry => 'Try again';

  @override
  String get screenTimeRestricted =>
      'If Android says the setting is restricted: open App info, tap the menu (⋮), choose “Allow restricted settings”, then try again.';

  @override
  String get screenTimeAppInfo => 'App info';

  @override
  String get screenTimeToday => 'Today';

  @override
  String get screenTimeWeek => 'Last 7 days';

  @override
  String get screenTimeMostUsed => 'Most used today';

  @override
  String get screenTimeOtherApps => 'Other apps';

  @override
  String get screenTimeNoData => 'No data';

  @override
  String get screenTimeNoApps => 'No app use recorded today.';

  @override
  String get screenTimeChart => 'Screen time over the last 7 days';

  @override
  String get screenTimeDayNote =>
      'A day starts at the hour set in Settings. Android keeps usage history for a few days only.';

  @override
  String screenTimeWithin(String limit) {
    return 'Within the $limit limit';
  }

  @override
  String screenTimeOver(String over, String limit) {
    return 'Over the $limit limit by $over';
  }

  @override
  String get backupTasks => 'Tasks';

  @override
  String get backupTaskLists => 'Task lists';

  @override
  String get backupTaskSessions => 'Time spent on tasks';

  @override
  String get backupAppointments => 'Appointments';

  @override
  String get backupAppointmentChanges => 'Changed dates of repeating appointments';

  @override
  String get backupNotes => 'Notes';

  @override
  String get backupNoteFolders => 'Note folders';

  @override
  String get settingsDeletedTask => 'Task';

  @override
  String get settingsDeletedTaskList => 'Task list';

  @override
  String get settingsDeletedAppointment => 'Appointment';

  @override
  String get settingsDeletedNote => 'Note';

  @override
  String get settingsDeletedNoteFolder => 'Note folder';

  @override
  String get settingsDeletedUntitled => 'Untitled';

  @override
  String get backupWeekReviews => 'Week reviews';

  @override
  String get settingsDeletedWeekReview => 'Week review';

  @override
  String get settingsSectionGeneral => 'General';

  @override
  String get settingsSectionFeel => 'Look and feel';

  @override
  String get settingsSectionData => 'Your data';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsFollowDevice => 'Device';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsDayStart => 'Day starts at';

  @override
  String get settingsDayStartHint => 'Late nights count for the day before';

  @override
  String settingsDayStartExample(String time) {
    return 'An entry logged at $time counts for the day before.';
  }

  @override
  String get settingsDayStartKept => 'Entries you have already logged keep their day.';

  @override
  String get settingsDayStartWheel => 'Hour at which the day starts';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsHapticsOff => 'Off';

  @override
  String get settingsHapticsLight => 'Light';

  @override
  String get settingsHapticsFull => 'Full';

  @override
  String get settingsHapticsLightHint =>
      'Light keeps the moments that matter: saving, timers and errors.';

  @override
  String get settingsHapticsRich =>
      'This device has a precise motor, so each action has its own feel.';

  @override
  String get settingsHapticsClear => 'This device plays the standard Android touch effects.';

  @override
  String get settingsHapticsReduced =>
      'This device has a simple motor, so only saving, errors and long presses are felt.';

  @override
  String get settingsHapticsSystem => 'This device plays the standard iOS touch effects.';

  @override
  String get settingsHapticsBlocked =>
      'Touch feedback is off in your device settings, so nothing plays.';

  @override
  String get settingsHapticsNone => 'Not available on this device';

  @override
  String get settingsGlass => 'Glass';

  @override
  String get settingsGlassRefractive => 'Refractive';

  @override
  String get settingsGlassFrosted => 'Frosted';

  @override
  String get settingsGlassSolid => 'Solid';

  @override
  String get settingsGlassAutomatic => 'Automatic';

  @override
  String get settingsGlassAutomaticHint => 'The best look this device can keep up with';

  @override
  String get settingsGlassRefractiveHint => 'Bends what is behind it and uses the most battery';

  @override
  String get settingsGlassFrostedHint => 'Blurs what is behind it';

  @override
  String get settingsGlassSolidHint => 'A plain dark surface that uses the least battery';

  @override
  String get settingsGlassNow => 'Showing now';

  @override
  String get settingsGlassSlow =>
      'The app went down a level because this device was drawing the glass too slowly.';

  @override
  String get settingsGlassUnsupported => 'This device cannot draw refractive glass.';

  @override
  String get settingsGlassContrast =>
      'High contrast is on in your device settings, so the glass is solid.';

  @override
  String get settingsGlassReturn => 'Return to refractive';

  @override
  String get settingsBarIndicator => 'Bottom bar indicator';

  @override
  String get settingsBarIndicatorBubble => 'Bubble';

  @override
  String get settingsBarIndicatorPill => 'Pill';

  @override
  String get settingsBarIndicatorBubbleHint =>
      'A drop of liquid glass that slides over the tabs. Hold it to drag it.';

  @override
  String get settingsBarIndicatorPillHint => 'A lit pill behind the open tab';

  @override
  String get settingsBarIndicatorUnavailable =>
      'With solid glass or reduced motion, the pill is shown instead of the bubble.';

  @override
  String get settingsMotion => 'Motion';

  @override
  String get settingsMotionReduced => 'Reduced';

  @override
  String get settingsMotionSystemHint => 'Follows the motion setting of your device.';

  @override
  String get settingsMotionSystemReducedHint =>
      'Your device asks for less motion, and the app follows it.';

  @override
  String get settingsMotionReducedHint => 'Short fades replace movement.';

  @override
  String get settingsExportJson => 'Full backup';

  @override
  String get settingsExportJsonHint => 'A JSON file that can be imported again';

  @override
  String get settingsExportCsv => 'Export entries';

  @override
  String get settingsExportCsvHint => 'A CSV file for spreadsheets';

  @override
  String get settingsImport => 'Import a backup';

  @override
  String get settingsImportHint => 'You see what changes before anything is merged';

  @override
  String get settingsWorking => 'Working';

  @override
  String settingsExportSaved(String name) {
    return 'Saved: $name';
  }

  @override
  String settingsExportDownloaded(String name) {
    return 'Download started: $name';
  }

  @override
  String get settingsExportFailed => 'The file could not be saved. Try again.';

  @override
  String get settingsExportEmpty => 'There are no entries to export yet.';

  @override
  String get settingsImportDone => 'The backup has been merged.';

  @override
  String get settingsImportUnreadable => 'The file could not be opened. Try again.';

  @override
  String get settingsImportNotExport => 'This file is not a Disciline backup.';

  @override
  String get settingsImportNewer =>
      'This backup comes from a newer version. Update the app, then try again.';

  @override
  String get settingsImportDamaged => 'This backup is damaged. Nothing has been changed.';

  @override
  String get settingsImportFailed =>
      'The merge did not finish. Import the file again to complete it.';

  @override
  String get settingsImportTitle => 'Merge this backup?';

  @override
  String settingsImportDate(String date) {
    return 'Exported on $date';
  }

  @override
  String get settingsImportTrackers => 'Trackers';

  @override
  String get settingsImportCategories => 'Categories';

  @override
  String get settingsImportEntries => 'Entries';

  @override
  String settingsImportNew(int count) {
    return 'New: $count';
  }

  @override
  String settingsImportUpdated(int count) {
    return 'Updated: $count';
  }

  @override
  String settingsImportDeleted(int count) {
    return 'Deleted here: $count';
  }

  @override
  String get settingsImportDeletedHint => 'What is deleted here moves to Recently deleted.';

  @override
  String get settingsImportArchive => 'Recently deleted';

  @override
  String settingsImportArchiveCount(int count) {
    return 'Added to the list: $count';
  }

  @override
  String settingsImportTimer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count running timers',
      one: '1 running timer',
    );
    return '$_temp0';
  }

  @override
  String settingsImportTimerHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continue on this device',
      one: 'Continues on this device',
    );
    return '$_temp0';
  }

  @override
  String settingsImportKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records are already up to date here and stay as they are.',
      one: '1 record is already up to date here and stays as it is.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportOrphans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries are left out because their tracker is missing.',
      one: '1 entry is left out because its tracker is missing.',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportNothing => 'Everything in this backup is already on this device.';

  @override
  String get settingsImportSettings => 'Use its settings too';

  @override
  String get settingsImportSettingsHint => 'Language, day start, vibration, glass and motion';

  @override
  String get settingsImportAction => 'Merge';

  @override
  String get settingsDeleted => 'Recently deleted';

  @override
  String get settingsDeletedHint => 'Kept for 30 days';

  @override
  String get settingsDeletedEmpty => 'Nothing has been deleted in the last 30 days.';

  @override
  String get settingsDeletedTracker => 'Tracker';

  @override
  String get settingsDeletedCategory => 'Category';

  @override
  String settingsDeletedDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed for good in $count days',
      one: 'Removed for good in 1 day',
    );
    return '$_temp0';
  }

  @override
  String settingsDeletedHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deleted entries will appear here once their tracker is restored.',
      one: '1 deleted entry will appear here once its tracker is restored.',
    );
    return '$_temp0';
  }

  @override
  String get settingsDeletedRestore => 'Restore';

  @override
  String settingsDeletedRestored(String name) {
    return 'Restored: $name';
  }

  @override
  String get settingsDeletedMore => 'Show more';

  @override
  String get settingsValueYes => 'Yes';

  @override
  String get settingsValueNo => 'No';

  @override
  String get settingsVersion => 'Version';

  @override
  String get shellOpenSettings => 'Open settings';

  @override
  String get shellTabTimeline => 'Timeline';

  @override
  String get shellTabLibrary => 'Library';

  @override
  String shellOpenTimer(String name) {
    return 'Open the timer: $name';
  }

  @override
  String streakUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days in a row',
      one: 'day in a row',
    );
    return '$_temp0';
  }

  @override
  String streakAnnounce(String name, int count) {
    return '$name: $count days in a row';
  }

  @override
  String get tasksNew => 'New task';

  @override
  String get tasksEdit => 'Edit task';

  @override
  String get tasksDelete => 'Delete task';

  @override
  String get tasksGone => 'This task no longer exists.';

  @override
  String get tasksSaveFailed => 'The task could not be saved. Try again.';

  @override
  String get tasksTitle => 'Title';

  @override
  String get tasksTitleHint => 'What is there to do?';

  @override
  String get tasksTitleMissing => 'Write a title.';

  @override
  String get tasksNote => 'Note';

  @override
  String get tasksWhen => 'When';

  @override
  String get tasksWorkDate => 'Work on it';

  @override
  String get tasksWorkDateHint => 'Puts it in the plan of that day';

  @override
  String get tasksDeadline => 'Deadline';

  @override
  String get tasksDeadlineHint => 'When it must be done';

  @override
  String get tasksRepeatNeedsDate => 'A repeating task needs a day to begin on.';

  @override
  String get tasksWorkPastDeadline => 'The work is planned after the deadline.';

  @override
  String get tasksEstimate => 'Estimate';

  @override
  String get tasksEstimateNone => 'No estimate';

  @override
  String tasksEstimateIs(String duration) {
    return 'Estimate $duration';
  }

  @override
  String get tasksTimeSpent => 'Time spent';

  @override
  String get tasksTimeNone => 'None yet';

  @override
  String get tasksNoSessions => 'No time has been spent on this task yet.';

  @override
  String tasksSessionDeleted(String duration) {
    return 'Deleted $duration';
  }

  @override
  String tasksSpentBefore(String duration) {
    return '$duration spent before';
  }

  @override
  String get tasksSteps => 'Steps';

  @override
  String get tasksStepAdd => 'Add a step';

  @override
  String get tasksStepHint => 'Step';

  @override
  String tasksStepNumber(String number) {
    return 'Step $number';
  }

  @override
  String tasksStepRemove(String title) {
    return 'Remove the step $title';
  }

  @override
  String tasksStepRemoved(String title) {
    return 'Removed: $title';
  }

  @override
  String tasksStepsDone(String ratio) {
    return '$ratio steps';
  }

  @override
  String get tasksDetails => 'Details';

  @override
  String get tasksPriority => 'Priority';

  @override
  String get tasksPriorityNone => 'None';

  @override
  String get tasksPriorityLow => 'Low';

  @override
  String get tasksPriorityMedium => 'Medium';

  @override
  String get tasksPriorityHigh => 'High';

  @override
  String get tasksTags => 'Tags';

  @override
  String get tasksTagNew => 'New tag';

  @override
  String get tasksEditTags => 'Tags';

  @override
  String get tasksTracker => 'Log time to';

  @override
  String get tasksTrackerNone => 'No tracker';

  @override
  String get tasksTrackerNote => 'Time spent on the task is logged to this tracker too.';

  @override
  String get tasksList => 'List';

  @override
  String get tasksLists => 'Lists';

  @override
  String get tasksListAll => 'All';

  @override
  String get tasksListNone => 'No list';

  @override
  String get tasksListNew => 'New list';

  @override
  String get tasksListEdit => 'Edit list';

  @override
  String get tasksListsEdit => 'Edit lists';

  @override
  String tasksListEditNamed(String name) {
    return 'Edit the list $name';
  }

  @override
  String get tasksListName => 'Name of the list';

  @override
  String get tasksListNameMissing => 'Write a name.';

  @override
  String get tasksListDelete => 'Delete the list, keep its tasks';

  @override
  String tasksListDeletedToast(String name) {
    return 'Deleted the list $name';
  }

  @override
  String get tasksListsEmpty => 'Lists keep tasks that belong together, each in its own color.';

  @override
  String get tasksListChoose => 'Move to a list';

  @override
  String tasksListCount(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count open tasks',
      one: '$name, 1 open task',
      zero: '$name, no open tasks',
    );
    return '$_temp0';
  }

  @override
  String get tasksViewOpen => 'Open';

  @override
  String get tasksViewDone => 'Done';

  @override
  String get tasksViewDeleted => 'Deleted';

  @override
  String get tasksEmptyOpen => 'Nothing to do. Write down the next thing.';

  @override
  String get tasksEmptyFilter => 'No task matches the filter.';

  @override
  String get tasksEmptyDone => 'Finished tasks appear here.';

  @override
  String get tasksEmptyDeleted => 'Nothing was deleted in the last 30 days.';

  @override
  String get tasksBucketLeftOver => 'From earlier days';

  @override
  String get tasksBucketSoon => 'Next 7 days';

  @override
  String get tasksBucketLater => 'Later';

  @override
  String get tasksBucketUnplanned => 'Not planned';

  @override
  String get tasksFilter => 'Filter';

  @override
  String tasksFilterOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filter, $count conditions set',
      one: 'Filter, 1 condition set',
    );
    return '$_temp0';
  }

  @override
  String get tasksFilterClear => 'Clear the filter';

  @override
  String get tasksSearch => 'Search tasks';

  @override
  String tasksSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get tasksSelect => 'Select';

  @override
  String get tasksSelectionClose => 'Stop selecting';

  @override
  String get tasksActions => 'Actions';

  @override
  String tasksMore(String title) {
    return 'More for $title';
  }

  @override
  String tasksMarkDone(String title) {
    return 'Done: $title';
  }

  @override
  String get tasksComplete => 'Complete';

  @override
  String get tasksReopen => 'Reopen';

  @override
  String get tasksRate => 'Rate';

  @override
  String get tasksRateTitle => 'How well did it go?';

  @override
  String tasksQualityIs(String rating) {
    return 'Quality $rating';
  }

  @override
  String tasksDoneAt(String time) {
    return 'Done at $time';
  }

  @override
  String get tasksPlanToday => 'Today';

  @override
  String get tasksPlanTomorrow => 'Tomorrow';

  @override
  String get tasksPlanOther => 'Another day';

  @override
  String get tasksUnplan => 'Remove from the plan';

  @override
  String get tasksMoveToList => 'Move to a list';

  @override
  String get tasksDeleteRepeating => 'This task repeats. Delete which?';

  @override
  String get tasksMoveRepeating => 'This task repeats. Move which?';

  @override
  String tasksStartTimer(String title) {
    return 'Start the timer for $title';
  }

  @override
  String tasksTimerKept(String duration, String title) {
    return 'Logged $duration on $title';
  }

  @override
  String get tasksTimerCompleteTask => 'Complete the task';

  @override
  String tasksPlannedFor(String day) {
    return 'Planned for $day';
  }

  @override
  String tasksDeadlineOn(String day) {
    return 'Due $day';
  }

  @override
  String tasksDeadlinePassed(String day) {
    return 'Was due $day';
  }

  @override
  String tasksPostponed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Postponed $count times',
      two: 'Postponed twice',
      one: 'Postponed once',
    );
    return '$_temp0';
  }

  @override
  String tasksCompletedNext(String title, String day) {
    return 'Done: $title. Next: $day';
  }

  @override
  String tasksCompletedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks done',
      one: 'Done: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksReopenedToast(String title) {
    return 'Reopened: $title';
  }

  @override
  String tasksRatedToast(String title, String rating) {
    return '$title: $rating';
  }

  @override
  String tasksRatingCleared(String title) {
    return 'Rating removed: $title';
  }

  @override
  String tasksPlannedToast(int count, String title, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks moved to $day',
      one: '$title: $day',
    );
    return '$_temp0';
  }

  @override
  String tasksPlannedPastDeadline(String title, String day) {
    return '$title: $day, after its deadline';
  }

  @override
  String tasksUnplannedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks taken out of the plan',
      one: 'Out of the plan: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksMovedToast(int count, String title, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks moved to $list',
      one: '$title is in $list',
    );
    return '$_temp0';
  }

  @override
  String tasksMovedOutToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks taken out of their lists',
      one: '$title is in no list',
    );
    return '$_temp0';
  }

  @override
  String tasksTaggedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags changed on $count tasks',
      one: 'Tags changed: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksDeletedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks deleted',
      one: 'Deleted: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksRestoredToast(String title) {
    return 'Restored: $title';
  }

  @override
  String tasksAddedToast(String title) {
    return 'Added: $title';
  }

  @override
  String tasksAddedOnToast(String day, String title) {
    return 'Added for $day: $title';
  }

  @override
  String tasksSavedToast(String title) {
    return 'Saved: $title';
  }

  @override
  String get tasksTriageTitle => 'From earlier days';

  @override
  String get tasksTriageNote => 'These were not finished on their day. What should happen to them?';

  @override
  String get tasksTriageAllToday => 'All to today';

  @override
  String get tasksTriageOther => 'Later';

  @override
  String get tasksTriageOpen => 'Decide';

  @override
  String tasksTriagedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks settled',
      one: '1 task settled',
    );
    return '$_temp0';
  }

  @override
  String get timelineView => 'Timeline';

  @override
  String get timelineDay => 'Day';

  @override
  String get timelineWeek => 'Week';

  @override
  String get timelineMonth => 'Month';

  @override
  String get timelineYear => 'Year';

  @override
  String get timelineGoTo => 'Go to a date';

  @override
  String get timelineEmpty => 'Nothing here yet. Tap the line to add something at that moment.';

  @override
  String get timelineAnyTime => 'Any time';

  @override
  String get timelineRunning => 'The timer is running';

  @override
  String get timelinePaused => 'The timer is paused';

  @override
  String timelineSince(String time) {
    return 'Since $time';
  }

  @override
  String timelineOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue',
      one: '1 overdue',
    );
    return '$_temp0';
  }

  @override
  String timelineDue(String title) {
    return 'Due: $title';
  }

  @override
  String get timelineDueRow => 'Deadline';

  @override
  String timelineDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String timelineDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days late',
      one: '1 day late',
    );
    return '$_temp0';
  }

  @override
  String timelineLeft(String duration) {
    return '$duration left';
  }

  @override
  String timelineLate(String duration) {
    return '$duration late';
  }

  @override
  String timelineSummary(String kind, String title, String when) {
    return '$kind: $title, $when';
  }

  @override
  String get timelineKindLogged => 'Logged';

  @override
  String get timelineKindTimer => 'Timer';

  @override
  String get timelineKindTask => 'Task';

  @override
  String get timelineKindDone => 'Finished task';

  @override
  String get timelineKindOverdue => 'Overdue task';

  @override
  String get timelineKindAppointment => 'Appointment';

  @override
  String get timelineAddAt => 'Add here';

  @override
  String get timelineAddTask => 'Task';

  @override
  String get timelineAddAppointment => 'Appointment';

  @override
  String get timelineStartTimer => 'Start timer';

  @override
  String get timelineOpenTimer => 'Open timer';

  @override
  String get timelineBringBack => 'Bring back';

  @override
  String get timelinePostpone => 'Postpone';

  @override
  String get timelineMore => 'More';

  @override
  String get timelineOpenTask => 'Open task';

  @override
  String timelineGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items at this moment',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String timelineEstimateToast(String title, String duration) {
    return '$title: estimate $duration';
  }

  @override
  String timelineLoggedToast(String title, String hours) {
    return '$title: $hours';
  }

  @override
  String get timelineChangeFailed => 'The change could not be saved.';

  @override
  String get timerNoticeChannel => 'Running timers';

  @override
  String get timerNoticeChannelDescription => 'A silent notification for each running timer.';

  @override
  String get timerNoticeFinish => 'Finish';

  @override
  String get planTitle => 'Plan for today';

  @override
  String planProgress(String done, String count) {
    return '$done of $count done';
  }

  @override
  String planRate(String title) {
    return 'Rate $title';
  }

  @override
  String planLeftOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks from earlier days',
      one: '1 task from an earlier day',
    );
    return '$_temp0';
  }

  @override
  String get planLeftOverHint => 'Today, later, or drop it?';

  @override
  String get todayAdherence => 'Today’s adherence';

  @override
  String todayDelta(String delta) {
    return '$delta from yesterday';
  }

  @override
  String get todaySameAsYesterday => 'Same as yesterday';

  @override
  String todayDayLabel(String weekday, String day, String month) {
    return '$weekday, $month $day';
  }

  @override
  String get todayChart => 'Adherence over the last 7 days';

  @override
  String todayNow(String time) {
    return 'Now $time';
  }

  @override
  String todayStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Today’s timeline, with $count sessions',
      one: 'Today’s timeline, with 1 session',
      zero: 'Today’s timeline, with no sessions yet',
    );
    return '$_temp0';
  }

  @override
  String get todayEmptyMessage => 'Track what matters to you, with the fields you choose.';

  @override
  String get todayWelcomeTitle => 'Your day, on one line';

  @override
  String get todayCreateFirst => 'Create your first tracker';

  @override
  String get todayNothingScheduled => 'Nothing is scheduled for today.';

  @override
  String get todayLogEntry => 'Log an entry';

  @override
  String todayLimit(String value) {
    return 'Limit $value';
  }

  @override
  String todayAtLeast(String value) {
    return 'At least $value';
  }

  @override
  String todayBetween(String from, String to) {
    return 'Between $from and $to';
  }

  @override
  String todayUntil(String time) {
    return 'By $time';
  }

  @override
  String todayFrom(String time) {
    return 'From $time';
  }

  @override
  String todayWeekProgress(String done, String target) {
    return '$done of $target this week';
  }

  @override
  String get todaySkipped => 'Skipped today';

  @override
  String get todayLogged => 'Logged';

  @override
  String get todayTimerRunning => 'Timer running';

  @override
  String get todayTimerPaused => 'Paused';

  @override
  String get todayPause => 'Pause';

  @override
  String get todayResume => 'Resume';

  @override
  String get todayFinish => 'Finish';

  @override
  String todayStartTimer(String name) {
    return 'Start the timer for $name';
  }

  @override
  String todayAddOne(String name) {
    return 'Add one to $name';
  }

  @override
  String todayMarkDone(String name) {
    return 'Mark $name as done';
  }

  @override
  String todayOneAdded(String name) {
    return 'Added one to $name';
  }

  @override
  String todayTimerPlace(int place, int count) {
    return '$place of $count';
  }

  @override
  String get todayReorder => 'Reorder';

  @override
  String get editorTitleNew => 'New tracker';

  @override
  String get editorTitleEdit => 'Edit tracker';

  @override
  String get editorMissing => 'This tracker no longer exists.';

  @override
  String get editorSaveFailed => 'The tracker was not saved. Try again.';

  @override
  String get editorDiscarded => 'Changes discarded';

  @override
  String get editorTemplatesTitle => 'Start from an example, or fill it in yourself';

  @override
  String get editorExamples => 'Or start from an example and make it yours';

  @override
  String editorTemplateApplied(String name) {
    return 'Your entries were replaced by “$name”';
  }

  @override
  String get editorTemplateSleep => 'Sleep';

  @override
  String get editorTemplateStudy => 'Study time';

  @override
  String get editorTemplateWater => 'Water';

  @override
  String get editorTemplateProtein => 'Protein';

  @override
  String get editorTemplatePhone => 'Phone time';

  @override
  String get editorTemplateFieldAsleep => 'Asleep';

  @override
  String get editorTemplateFieldQuality => 'Quality';

  @override
  String get editorTemplateFieldTime => 'Time spent';

  @override
  String get editorTemplateFieldTopic => 'Topic';

  @override
  String get editorTemplateFieldAmount => 'Amount';

  @override
  String get editorTemplateUnitCups => 'cups';

  @override
  String get editorTemplateUnitGrams => 'g';

  @override
  String get editorNameLabel => 'Tracker name';

  @override
  String get editorNameMissing => 'Give the tracker a name.';

  @override
  String get editorColorLabel => 'Colour';

  @override
  String editorColorName(String color) {
    String _temp0 = intl.Intl.selectLogic(color, {
      'blue': 'Blue',
      'green': 'Green',
      'pink': 'Pink',
      'cyan': 'Cyan',
      'amber': 'Amber',
      'violet': 'Violet',
      'orange': 'Orange',
      'lime': 'Lime',
      'red': 'Red',
      'orchid': 'Orchid',
      'silver': 'Silver',
      'other': 'Colour',
    });
    return '$_temp0';
  }

  @override
  String get editorColorCustom => 'Custom colour';

  @override
  String get editorColorHue => 'Hue';

  @override
  String get editorColorStrength => 'Strength';

  @override
  String get editorColorBrightness => 'Brightness';

  @override
  String get editorIconTitle => 'Icon';

  @override
  String get editorIconChange => 'Change the icon';

  @override
  String get editorIconTabIcons => 'Icons';

  @override
  String get editorIconTabEmoji => 'Emoji';

  @override
  String get editorIconTabLetters => 'Letters';

  @override
  String get editorIconSearch => 'Search for an icon';

  @override
  String get editorIconOutline => 'Outline';

  @override
  String get editorIconNoResults => 'No icon matches this search';

  @override
  String get editorIconNoResultsHint => 'Try another word, or use an emoji or letters.';

  @override
  String get editorIconSuggested => 'Suggested';

  @override
  String editorIconSuggestion(String name) {
    return 'Suggested icon: $name';
  }

  @override
  String get editorIconRecent => 'Recently used';

  @override
  String get editorIconEmojiHint => 'Type an emoji';

  @override
  String get editorIconLettersHint => 'One or two letters';

  @override
  String editorIconGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'study': 'Study',
      'work': 'Work',
      'health': 'Health',
      'sleep': 'Sleep',
      'fitness': 'Sport',
      'food': 'Food',
      'drink': 'Drinks',
      'faith': 'Faith',
      'money': 'Money',
      'home': 'Home',
      'family': 'Family',
      'hobbies': 'Hobbies',
      'travel': 'Travel',
      'technology': 'Technology',
      'quit': 'Quitting',
      'mood': 'Mood',
      'nature': 'Nature',
      'animals': 'Animals',
      'vehicles': 'Vehicles',
      'other': 'Signs',
    });
    return '$_temp0';
  }

  @override
  String get editorFieldsTitle => 'What you record';

  @override
  String get editorFieldsEmpty => 'Choose the first thing to record.';

  @override
  String get editorFieldsMissing => 'Add at least one field.';

  @override
  String get editorFieldAdd => 'Add a field';

  @override
  String get editorFieldPickType => 'What kind of field?';

  @override
  String get editorFieldTitle => 'Field';

  @override
  String editorFieldType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'timeRange': 'Time range',
      'timeOfDay': 'Time of day',
      'duration': 'Duration',
      'number': 'Number',
      'yesNo': 'Done or not',
      'rating': 'Rating',
      'singleSelect': 'One choice',
      'multiSelect': 'Several choices',
      'text': 'Text',
      'other': 'Field',
    });
    return '$_temp0';
  }

  @override
  String editorFieldTypeHint(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'timeRange': 'A start and an end. A timer can fill it.',
      'timeOfDay': 'A moment in the day, such as waking up.',
      'duration': 'How long it took. A timer can fill it.',
      'number': 'An amount, with a unit if you like.',
      'yesNo': 'One tap when it is done.',
      'rating': 'A score on a scale you set.',
      'singleSelect': 'One item from your own list.',
      'multiSelect': 'Any number of items from your own list.',
      'text': 'A short note.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get editorFieldChangeType => 'Change type';

  @override
  String get editorFieldTypeFixed => 'The type stays as it is, because past entries use it.';

  @override
  String get editorFieldName => 'Field name';

  @override
  String get editorFieldNameMissing => 'Give the field a name.';

  @override
  String get editorFieldNameTaken => 'Another field has this name.';

  @override
  String get editorFieldRemove => 'Remove field';

  @override
  String editorFieldRemoved(String name) {
    return '“$name” was removed';
  }

  @override
  String get editorFieldMain => 'Main';

  @override
  String get editorUnitLabel => 'Unit';

  @override
  String get editorUnitHint => 'Optional, such as pages or km';

  @override
  String get editorRatingMax => 'Highest rating';

  @override
  String editorRatingRange(int max) {
    return '1 to $max';
  }

  @override
  String get editorOptionsLabel => 'Choices';

  @override
  String editorOptionHint(int number) {
    return 'Choice $number';
  }

  @override
  String get editorOptionAdd => 'Add a choice';

  @override
  String get editorOptionRemove => 'Remove choice';

  @override
  String get editorOptionsMissing => 'Add at least one choice.';

  @override
  String get editorOptionBlank => 'Name each choice, or remove it.';

  @override
  String get editorGoalTitle => 'Goal';

  @override
  String get editorGoalMainField => 'Main field, which the goal reads';

  @override
  String get editorGoalNone => 'None';

  @override
  String get editorGoalAtLeast => 'At least';

  @override
  String get editorGoalAtMost => 'At most';

  @override
  String get editorGoalBetween => 'Between';

  @override
  String get editorGoalAfter => 'After';

  @override
  String get editorGoalBefore => 'Before';

  @override
  String get editorGoalTarget => 'Target';

  @override
  String get editorGoalLimit => 'Limit';

  @override
  String get editorGoalLowest => 'Lowest';

  @override
  String get editorGoalHighest => 'Highest';

  @override
  String get editorGoalEarliest => 'Earliest';

  @override
  String get editorGoalLatest => 'Latest';

  @override
  String get editorGoalSet => 'Enter';

  @override
  String get editorGoalValueMissing => 'Enter a value for the goal.';

  @override
  String get editorGoalValueZero => 'The value must be above zero.';

  @override
  String get editorGoalOrder => 'The lowest value is above the highest.';

  @override
  String get editorGoalPreviewNone => 'Entries are recorded without a score.';

  @override
  String get editorGoalPreviewDone => 'The day counts once you mark it done.';

  @override
  String get editorGoalPreviewUnmeasured =>
      'This kind of field cannot have a goal. To set one, add a number, a duration, a rating or a time.';

  @override
  String editorGoalPreviewAtLeast(String value) {
    return 'Reach $value or more in a day.';
  }

  @override
  String editorGoalPreviewAtLeastPart(String value, String percent) {
    return 'Less counts in proportion: $value gives $percent.';
  }

  @override
  String editorGoalPreviewAtMost(String value) {
    return 'Stay at $value or less in a day.';
  }

  @override
  String editorGoalPreviewAtMostPart(String value, String percent) {
    return 'Within the limit the day counts in full. Above it the score falls: $value gives $percent.';
  }

  @override
  String editorGoalPreviewZero(String percent) {
    return 'Keep the day at zero. Anything above it gives $percent.';
  }

  @override
  String get editorGoalPreviewLogZero =>
      'A day with nothing logged does not count, so log 0 when there was none.';

  @override
  String editorGoalPreviewBetween(String lower, String upper) {
    return 'Stay between $lower and $upper in a day. The further outside, the lower the score.';
  }

  @override
  String editorGoalPreviewRatingAtLeast(String value, String max) {
    return 'The average rating of the day should be $value out of $max, or higher.';
  }

  @override
  String editorGoalPreviewRatingAtMost(String value, String max) {
    return 'The average rating of the day should be $value out of $max, or lower.';
  }

  @override
  String editorGoalPreviewRatingBetween(String lower, String upper, String max) {
    return 'The average rating of the day should be between $lower and $upper out of $max.';
  }

  @override
  String editorGoalPreviewTimeAfter(String time) {
    return 'The time should be $time or later.';
  }

  @override
  String editorGoalPreviewTimeBefore(String time) {
    return 'The time should be $time or earlier.';
  }

  @override
  String editorGoalPreviewTimeBetween(String lower, String upper) {
    return 'The time should fall between $lower and $upper.';
  }

  @override
  String get editorGoalHistory => 'Past days keep the goal they were logged with.';

  @override
  String editorHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String editorMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String editorPairJoin(String first, String second) {
    return '$first and $second';
  }

  @override
  String editorListSeparator(String first, String second) {
    return '$first, $second';
  }

  @override
  String editorListMiddle(String first, String second) {
    return '$first, $second';
  }

  @override
  String get editorScheduleTitle => 'Schedule';

  @override
  String get editorScheduleDaily => 'Every day';

  @override
  String get editorScheduleWeekdays => 'Chosen days';

  @override
  String get editorScheduleWeekly => 'Times a week';

  @override
  String get editorScheduleInterval => 'Every few days';

  @override
  String get editorScheduleNeedsGoal => 'Set a goal first, then choose the days it is due.';

  @override
  String get editorScheduleTimesLabel => 'Times';

  @override
  String editorScheduleTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      two: 'twice',
      one: 'once',
    );
    return '$_temp0';
  }

  @override
  String get editorScheduleGap => 'Repeat every';

  @override
  String editorScheduleDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get editorScheduleStart => 'First day';

  @override
  String editorScheduleToday(String date) {
    return 'Today, $date';
  }

  @override
  String get editorSchedulePreviewDaily => 'The goal is due every day.';

  @override
  String editorSchedulePreviewWeekdays(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The goal is due on $days.',
    );
    return '$_temp0';
  }

  @override
  String editorSchedulePreviewWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The goal is due $count times a week, on any days.',
      two: 'The goal is due twice a week, on any days.',
      one: 'The goal is due once a week, on any day.',
    );
    return '$_temp0';
  }

  @override
  String editorSchedulePreviewInterval(String dates) {
    return 'The next days are $dates.';
  }

  @override
  String get editorScheduleNoDays => 'Choose at least one day.';

  @override
  String get editorDetailsTitle => 'More';

  @override
  String get editorCategory => 'Category';

  @override
  String get editorCategoryNone => 'None';

  @override
  String get editorCategoryNew => 'New category';

  @override
  String get editorEntryMode => 'Entries per day';

  @override
  String get editorEntryOnce => 'One';

  @override
  String get editorEntryMany => 'Several';

  @override
  String get editorEntryOnceHint => 'Logging again on the same day replaces what was there.';

  @override
  String get editorEntryManyHint => 'Every entry of the day is kept.';

  @override
  String get editorTimeline => 'Show on timeline';

  @override
  String get editorTimelineHint =>
      'Its time ranges and timer sessions appear on the line of the day.';

  @override
  String get editorIncrease => 'Increase';

  @override
  String get editorDecrease => 'Decrease';

  @override
  String get editorPadDelete => 'Delete digit';

  @override
  String get editorPadPoint => 'Decimal point';

  @override
  String get trackersNew => 'New tracker';

  @override
  String get trackersFilterActive => 'Active';

  @override
  String get trackersFilterArchived => 'Archived';

  @override
  String get trackersFilterDeleted => 'Deleted';

  @override
  String get trackersEmptyActive =>
      'There are no trackers yet. Create one for anything you want to follow.';

  @override
  String get trackersEmptyArchived =>
      'No archived trackers. Archive one to put it aside and keep its history.';

  @override
  String get trackersEmptyDeleted => 'Nothing was deleted in the last 30 days.';

  @override
  String get trackersDeletedFooter =>
      'Deleted items stay here for 30 days, then they are removed for good.';

  @override
  String trackersDeletedDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Removed for good in $days days',
      one: 'Removed for good tomorrow',
      zero: 'Removed for good today',
    );
    return '$_temp0';
  }

  @override
  String get trackersNoCategory => 'No category';

  @override
  String get trackersCategoryEmpty => 'No trackers here yet';

  @override
  String trackersMore(String name) {
    return 'Options for $name';
  }

  @override
  String get trackersStatistics => 'Statistics';

  @override
  String get trackersDuplicate => 'Duplicate';

  @override
  String trackersCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String trackersCopyNameNumbered(String name, int number) {
    return '$name (copy $number)';
  }

  @override
  String get trackersCategory => 'Category';

  @override
  String get trackersArchive => 'Archive';

  @override
  String get trackersUnarchive => 'Return to active';

  @override
  String get trackersRestore => 'Restore';

  @override
  String get trackersMoveUp => 'Move up';

  @override
  String get trackersMoveDown => 'Move down';

  @override
  String trackersArchivedToast(String name) {
    return '“$name” is archived';
  }

  @override
  String trackersUnarchivedToast(String name) {
    return '“$name” is active again';
  }

  @override
  String trackersDeletedToast(String name) {
    return '“$name” is deleted';
  }

  @override
  String get trackersCategories => 'Categories';

  @override
  String get trackersCategoriesHint => 'Hold a category and drag it to change the order.';

  @override
  String get trackersCategoriesEmpty => 'Categories group your trackers, such as study or health.';

  @override
  String get trackersCategoryNew => 'New category';

  @override
  String get trackersCategoryRename => 'Edit category';

  @override
  String get trackersCategoryName => 'Name';

  @override
  String get trackersCategoryNameTaken => 'There is already a category with this name.';

  @override
  String get trackersCategoryNameEmpty => 'Write a name first.';

  @override
  String get trackersCategoryDelete => 'Delete category';

  @override
  String trackersCategoryDeletedToast(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its trackers have no category now.',
      one: 'Its tracker has no category now.',
      zero: 'It had no trackers.',
    );
    return '“$name” is deleted. $_temp0';
  }

  @override
  String trackersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trackers',
      one: '1 tracker',
      zero: 'No trackers',
    );
    return '$_temp0';
  }

  @override
  String get trackersMeasureTimeRange => 'From–to time';

  @override
  String get trackersMeasureTimeOfDay => 'Time of day';

  @override
  String get trackersMeasureDuration => 'Duration';

  @override
  String get trackersMeasureNumber => 'Number';

  @override
  String trackersMeasureNumberUnit(String unit) {
    return 'Number ($unit)';
  }

  @override
  String get trackersMeasureYesNo => 'Done or not';

  @override
  String trackersMeasureRating(int max) {
    return 'Rating out of $max';
  }

  @override
  String get trackersMeasureSingle => 'One choice';

  @override
  String get trackersMeasureMulti => 'Several choices';

  @override
  String get trackersMeasureText => 'Text';

  @override
  String trackersGoalAtLeast(String value) {
    return 'At least $value';
  }

  @override
  String trackersGoalAtMost(String value) {
    return 'At most $value';
  }

  @override
  String trackersGoalBetween(String from, String to) {
    return '$from to $to';
  }

  @override
  String trackersGoalFromTime(String time) {
    return 'At $time or later';
  }

  @override
  String trackersGoalByTime(String time) {
    return 'By $time';
  }

  @override
  String get trackersScheduleDaily => 'Every day';

  @override
  String trackersScheduleWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times a week',
      two: 'Twice a week',
      one: 'Once a week',
    );
    return '$_temp0';
  }

  @override
  String trackersScheduleEvery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      two: 'Every other day',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String trackersWeekdayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'd1': 'Mon',
      'd2': 'Tue',
      'd3': 'Wed',
      'd4': 'Thu',
      'd5': 'Fri',
      'd6': 'Sat',
      'other': 'Sun',
    });
    return '$_temp0';
  }

  @override
  String trackersWeekdayRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String get trackersListComma => ', ';

  @override
  String get trackersDragHint => 'Press and hold a tracker to drag it.';
}
