import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar'), Locale('en')];

  /// The app's name. It is the same in every language.
  ///
  /// In en, this message translates to:
  /// **'Disciline'**
  String get appName;

  /// Bottom bar tab: the Today screen.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// Bottom bar tab: the list of the user's trackers.
  ///
  /// In en, this message translates to:
  /// **'Trackers'**
  String get tabTrackers;

  /// Bottom bar tab: charts and adherence.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get tabAnalytics;

  /// Bottom bar tab: app settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// Label of the round add button in the bottom bar and of other add actions.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// Button: keep the changes.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// Button: leave without keeping the changes.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// Button: finish and close.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// Button: delete the item.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// Button on a toast: reverse the last action.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get actionUndo;

  /// Button: open the item for editing.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// Button: close a sheet or a screen.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// Button: go to the previous screen.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// Short marker for a time before noon, shown after the time: 7:00 AM.
  ///
  /// In en, this message translates to:
  /// **'AM'**
  String get timeAm;

  /// Short marker for a time after noon, shown after the time: 7:00 PM.
  ///
  /// In en, this message translates to:
  /// **'PM'**
  String get timePm;

  /// Short unit for hours, shown after a number: 1 h.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get unitHourShort;

  /// Short unit for minutes, shown after a number: 20 min.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get unitMinuteShort;

  /// Short unit for seconds, shown after a number: 45 s.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get unitSecondShort;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account and sync'**
  String get accountTitle;

  /// No description provided for @accountRowSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get accountRowSignedOut;

  /// No description provided for @accountRowSignedOutHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to have your records on all your devices'**
  String get accountRowSignedOutHint;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accountSignIn;

  /// No description provided for @accountSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get accountSignUp;

  /// No description provided for @accountEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountEmail;

  /// No description provided for @accountPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accountPassword;

  /// No description provided for @accountPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 10 characters'**
  String get accountPasswordHint;

  /// No description provided for @accountPasswordShow.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get accountPasswordShow;

  /// No description provided for @accountPasswordHide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get accountPasswordHide;

  /// No description provided for @accountWorking.
  ///
  /// In en, this message translates to:
  /// **'One moment'**
  String get accountWorking;

  /// No description provided for @accountIntro.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this device and work without a connection. With an account they are also kept in the cloud and are the same on all your devices.'**
  String get accountIntro;

  /// No description provided for @accountMergeNote.
  ///
  /// In en, this message translates to:
  /// **'The records on this device are added to the account. Nothing is lost.'**
  String get accountMergeNote;

  /// No description provided for @accountConfirm.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to {email}. Open it, then sign in here.'**
  String accountConfirm(String email);

  /// No description provided for @accountSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get accountSignedInAs;

  /// No description provided for @accountStatus.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get accountStatus;

  /// No description provided for @accountSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get accountSyncing;

  /// No description provided for @accountSyncedAt.
  ///
  /// In en, this message translates to:
  /// **'Last synced: {time}'**
  String accountSyncedAt(String time);

  /// No description provided for @accountNeverSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get accountNeverSynced;

  /// No description provided for @accountSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get accountSyncNow;

  /// No description provided for @accountSyncNowHint.
  ///
  /// In en, this message translates to:
  /// **'The app also syncs by itself after every change'**
  String get accountSyncNowHint;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignOutHint.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this device'**
  String get accountSignOutHint;

  /// No description provided for @accountAddHere.
  ///
  /// In en, this message translates to:
  /// **'Add to this account'**
  String get accountAddHere;

  /// No description provided for @accountProblemOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Your changes are saved here and are sent later.'**
  String get accountProblemOffline;

  /// No description provided for @accountProblemOfflineForm.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get accountProblemOfflineForm;

  /// No description provided for @accountProblemService.
  ///
  /// In en, this message translates to:
  /// **'The service did not answer as expected. Try again later.'**
  String get accountProblemService;

  /// No description provided for @accountProblemCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email or the password is wrong.'**
  String get accountProblemCredentials;

  /// No description provided for @accountProblemUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Open the link in the email we sent you first.'**
  String get accountProblemUnconfirmed;

  /// No description provided for @accountProblemTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Sign in instead.'**
  String get accountProblemTaken;

  /// No description provided for @accountProblemEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get accountProblemEmail;

  /// No description provided for @accountProblemPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a longer or less common password.'**
  String get accountProblemPassword;

  /// No description provided for @accountProblemAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get accountProblemAttempts;

  /// No description provided for @accountProblemSession.
  ///
  /// In en, this message translates to:
  /// **'You have been signed out. Sign in again to go on syncing.'**
  String get accountProblemSession;

  /// No description provided for @accountProblemOther.
  ///
  /// In en, this message translates to:
  /// **'The records on this device belong to another account. Add them to this one too, or sign out.'**
  String get accountProblemOther;

  /// No description provided for @accountProblemUpdate.
  ///
  /// In en, this message translates to:
  /// **'Another device uses a newer version. Update the app here to go on syncing.'**
  String get accountProblemUpdate;

  /// No description provided for @accountForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get accountForgot;

  /// No description provided for @accountResetIntro.
  ///
  /// In en, this message translates to:
  /// **'We send a code to your email. With it you choose a new password. Your other devices are signed out.'**
  String get accountResetIntro;

  /// No description provided for @accountResetSend.
  ///
  /// In en, this message translates to:
  /// **'Send the code'**
  String get accountResetSend;

  /// No description provided for @accountResetSent.
  ///
  /// In en, this message translates to:
  /// **'If {email} has an account, the code is on its way. Enter it here with your new password.'**
  String accountResetSent(String email);

  /// No description provided for @accountResetCode.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get accountResetCode;

  /// No description provided for @accountNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get accountNewPassword;

  /// No description provided for @accountResetSave.
  ///
  /// In en, this message translates to:
  /// **'Save and sign in'**
  String get accountResetSave;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteIntro.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account and everything it holds in the cloud, for good. The records on this device stay, and so do those on your other devices, but they are no longer synced.'**
  String get accountDeleteIntro;

  /// No description provided for @accountDeletePassword.
  ///
  /// In en, this message translates to:
  /// **'Your password, to confirm'**
  String get accountDeletePassword;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'The account is deleted. Your records are still on this device.'**
  String get accountDeleted;

  /// No description provided for @accountProblemPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get accountProblemPasswordEmpty;

  /// No description provided for @accountProblemPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'The password is wrong.'**
  String get accountProblemPasswordWrong;

  /// No description provided for @accountProblemCode.
  ///
  /// In en, this message translates to:
  /// **'The code is wrong or too old. Check it, or have a new one sent.'**
  String get accountProblemCode;

  /// No description provided for @accountProblemClosed.
  ///
  /// In en, this message translates to:
  /// **'New accounts are not open at the moment.'**
  String get accountProblemClosed;

  /// No description provided for @accountProblemFull.
  ///
  /// In en, this message translates to:
  /// **'The account is full. New changes stay on this device.'**
  String get accountProblemFull;

  /// No description provided for @agendaNew.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get agendaNew;

  /// No description provided for @agendaEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit appointment'**
  String get agendaEdit;

  /// No description provided for @agendaDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete appointment'**
  String get agendaDelete;

  /// No description provided for @agendaGone.
  ///
  /// In en, this message translates to:
  /// **'This appointment no longer exists.'**
  String get agendaGone;

  /// No description provided for @agendaSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The appointment could not be saved. Try again.'**
  String get agendaSaveFailed;

  /// No description provided for @agendaTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get agendaTitle;

  /// No description provided for @agendaTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What is it?'**
  String get agendaTitleHint;

  /// No description provided for @agendaTitleMissing.
  ///
  /// In en, this message translates to:
  /// **'Write a title.'**
  String get agendaTitleMissing;

  /// No description provided for @agendaEndsBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'It ends before it starts.'**
  String get agendaEndsBeforeStart;

  /// No description provided for @agendaNeverHappens.
  ///
  /// In en, this message translates to:
  /// **'With this repetition it never takes place.'**
  String get agendaNeverHappens;

  /// No description provided for @agendaWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get agendaWhen;

  /// No description provided for @agendaAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get agendaAllDay;

  /// No description provided for @agendaAllDayUntil.
  ///
  /// In en, this message translates to:
  /// **'All day, until {day}'**
  String agendaAllDayUntil(String day);

  /// No description provided for @agendaStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get agendaStarts;

  /// No description provided for @agendaEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get agendaEnds;

  /// Shown when the chosen day is not one the repetition falls on.
  ///
  /// In en, this message translates to:
  /// **'The first one is on {day}.'**
  String agendaFirstOn(String day);

  /// No description provided for @agendaDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get agendaDetails;

  /// No description provided for @agendaPlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get agendaPlace;

  /// No description provided for @agendaNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get agendaNote;

  /// Marks an appointment that is taking place.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get agendaNow;

  /// Heading of today's appointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get agendaToday;

  /// No description provided for @agendaChangeRepeating.
  ///
  /// In en, this message translates to:
  /// **'This appointment repeats. Change which?'**
  String get agendaChangeRepeating;

  /// No description provided for @agendaDeleteRepeating.
  ///
  /// In en, this message translates to:
  /// **'This appointment repeats. Delete which?'**
  String get agendaDeleteRepeating;

  /// No description provided for @agendaAddedToast.
  ///
  /// In en, this message translates to:
  /// **'Added: {title}'**
  String agendaAddedToast(String title);

  /// The appointment is not today. The day is one inside a sentence: tomorrow, Sunday, Monday 28 December.
  ///
  /// In en, this message translates to:
  /// **'Added for {day}: {title}'**
  String agendaAddedOnToast(String day, String title);

  /// No description provided for @agendaSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Saved: {title}'**
  String agendaSavedToast(String title);

  /// No description provided for @agendaDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Deleted: {title}'**
  String agendaDeletedToast(String title);

  /// Segment: look at one day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get analyticsPeriodDay;

  /// Segment: look at one week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get analyticsPeriodWeek;

  /// Segment: look at one month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get analyticsPeriodMonth;

  /// Segment: look at one year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get analyticsPeriodYear;

  /// Name of the period that holds today.
  ///
  /// In en, this message translates to:
  /// **'{period, select, day{Today} week{This week} month{This month} other{This year}}'**
  String analyticsCurrentPeriod(String period);

  /// Under the name of an earlier period: a tap returns to the current one.
  ///
  /// In en, this message translates to:
  /// **'{period, select, day{Back to today} week{Back to this week} month{Back to this month} other{Back to this year}}'**
  String analyticsBackToCurrent(String period);

  /// Button: go one period back. Read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'{period, select, day{Previous day} week{Previous week} month{Previous month} other{Previous year}}'**
  String analyticsPreviousPeriod(String period);

  /// Button: go one period forward. Read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'{period, select, day{Next day} week{Next week} month{Next month} other{Next year}}'**
  String analyticsNextPeriod(String period);

  /// A range of dates.
  ///
  /// In en, this message translates to:
  /// **'{first} – {last}'**
  String analyticsDateRange(String first, String last);

  /// One extra field of an entry, for example Subject: Physics.
  ///
  /// In en, this message translates to:
  /// **'{field}: {value}'**
  String analyticsFieldValue(String field, String value);

  /// Caption of the hero figure.
  ///
  /// In en, this message translates to:
  /// **'Overall adherence'**
  String get analyticsOverall;

  /// A percentage.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String analyticsPercentValue(String percent);

  /// Unit after the rolling adherence figure.
  ///
  /// In en, this message translates to:
  /// **'%'**
  String get analyticsPercentSign;

  /// Difference from the period before; change is signed, such as +5 or +1 h 20 min.
  ///
  /// In en, this message translates to:
  /// **'{period, select, day{{change} vs the day before} week{{change} vs the week before} month{{change} vs the month before} other{{change} vs the year before}}'**
  String analyticsChange(String period, String change);

  /// No difference from the period before.
  ///
  /// In en, this message translates to:
  /// **'{period, select, day{Same as the day before} week{Same as the week before} month{Same as the month before} other{Same as the year before}}'**
  String analyticsNoChange(String period);

  /// Screen reader summary of the adherence chart.
  ///
  /// In en, this message translates to:
  /// **'Adherence, {range}: {percent}% overall.'**
  String analyticsOverallChart(String range, String percent);

  /// Spoken summary of the day's line chart.
  ///
  /// In en, this message translates to:
  /// **'How adherence moved on {date}, from {first}% to {last}%.'**
  String analyticsDayChart(String date, String first, String last);

  /// Hero tile when nothing was scheduled.
  ///
  /// In en, this message translates to:
  /// **'No goals were scheduled in this period.'**
  String get analyticsNothingScheduled;

  /// Hero tile when no tracker has a goal.
  ///
  /// In en, this message translates to:
  /// **'Set a goal on a tracker to see your adherence here.'**
  String get analyticsNoGoals;

  /// Empty state of the analytics screen.
  ///
  /// In en, this message translates to:
  /// **'Your analytics start with your first tracker.'**
  String get analyticsEmpty;

  /// Button of the empty state.
  ///
  /// In en, this message translates to:
  /// **'Create a tracker'**
  String get analyticsCreateTracker;

  /// Header of the breakdown when there are categories.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get analyticsBreakdown;

  /// Header of the breakdown when the user has no categories.
  ///
  /// In en, this message translates to:
  /// **'By tracker'**
  String get analyticsBreakdownTrackers;

  /// Row that groups the trackers without a category.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get analyticsNoCategory;

  /// Between names in a list. Keep the space.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get analyticsListSeparator;

  /// Under the name of an archived tracker.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get analyticsArchived;

  /// Under a tracker's name: days on which its goal was met.
  ///
  /// In en, this message translates to:
  /// **'Met on {met} of {total, plural, one{1 day} other{{total} days}}'**
  String analyticsTrackerDays(int met, int total);

  /// Under the name of a tracker without a goal.
  ///
  /// In en, this message translates to:
  /// **'No goal, {count, plural, =0{no entries} one{1 entry} other{{count} entries}}'**
  String analyticsNoGoal(int count);

  /// Under a tracker with a goal when no day of the period counts.
  ///
  /// In en, this message translates to:
  /// **'No scheduled days'**
  String get analyticsNoScheduledDays;

  /// Screen reader hint on a collapsed category.
  ///
  /// In en, this message translates to:
  /// **'Show trackers'**
  String get analyticsExpandHint;

  /// Screen reader hint on an open category.
  ///
  /// In en, this message translates to:
  /// **'Hide trackers'**
  String get analyticsCollapseHint;

  /// Summary: every goal of the day was met; count is at least 2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, two{You met both goals.} other{You met all {count} goals.}}'**
  String analyticsSummaryAllMetInDay(int count);

  /// Summary: nothing was missed in the period.
  ///
  /// In en, this message translates to:
  /// **'You met every goal on every scheduled day.'**
  String get analyticsSummaryAllMet;

  /// Summary: more time than in the period before.
  ///
  /// In en, this message translates to:
  /// **'{period, select, week{You logged {amount} more for {name} than the week before.} month{You logged {amount} more for {name} than the month before.} other{You logged {amount} more for {name} than the year before.}}'**
  String analyticsSummaryMoreTime(String period, String name, String amount);

  /// Summary: a tracker improved; points is at least 10.
  ///
  /// In en, this message translates to:
  /// **'{period, select, week{Adherence to {name} rose by {points} points from the week before.} month{Adherence to {name} rose by {points} points from the month before.} other{Adherence to {name} rose by {points} points from the year before.}}'**
  String analyticsSummaryImproved(String period, String name, int points);

  /// Summary: an upper limit was respected on most days; total is at least 3.
  ///
  /// In en, this message translates to:
  /// **'You kept {name} within its limit on {met} of {total} days.'**
  String analyticsSummaryWithinLimit(String name, int met, int total);

  /// Summary: one day stood out. day is like Tuesday 22 December.
  ///
  /// In en, this message translates to:
  /// **'Your best day was {day}, at {percent}%.'**
  String analyticsSummaryBestDay(String day, int percent);

  /// Summary: the tracker with the highest adherence.
  ///
  /// In en, this message translates to:
  /// **'{name} was your most consistent tracker, at {percent}%.'**
  String analyticsSummaryStrongest(String name, int percent);

  /// Caption of a tracker's figure.
  ///
  /// In en, this message translates to:
  /// **'Total time'**
  String get analyticsTotalTime;

  /// Caption of a tracker's figure.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get analyticsTotal;

  /// Caption of a tracker's figure.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get analyticsAverage;

  /// Caption: the average clock time.
  ///
  /// In en, this message translates to:
  /// **'Average time'**
  String get analyticsAverageTime;

  /// Caption: how many days were answered yes.
  ///
  /// In en, this message translates to:
  /// **'Days done'**
  String get analyticsDaysDone;

  /// Caption: how many entries there are; also the header of the list of entries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get analyticsEntryCount;

  /// Caption of a small figure.
  ///
  /// In en, this message translates to:
  /// **'Average per logged day'**
  String get analyticsDailyAverage;

  /// Caption: when time ranges begin on average.
  ///
  /// In en, this message translates to:
  /// **'Average start'**
  String get analyticsAverageStart;

  /// Caption: when time ranges end on average.
  ///
  /// In en, this message translates to:
  /// **'Average end'**
  String get analyticsAverageEnd;

  /// Caption above a figure such as ± 25 min.
  ///
  /// In en, this message translates to:
  /// **'Start varies by'**
  String get analyticsStartSpread;

  /// Caption above a figure such as ± 25 min.
  ///
  /// In en, this message translates to:
  /// **'End varies by'**
  String get analyticsEndSpread;

  /// Caption above a figure such as ± 25 min.
  ///
  /// In en, this message translates to:
  /// **'Time varies by'**
  String get analyticsTimeSpread;

  /// Caption of the 30-day rate.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get analyticsRateCaption;

  /// After the number of days on which the goal was met.
  ///
  /// In en, this message translates to:
  /// **'of {total, plural, one{1 day} other{{total} days}}'**
  String analyticsRateOf(int total);

  /// Caption.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get analyticsCurrentStreak;

  /// Caption.
  ///
  /// In en, this message translates to:
  /// **'Longest streak'**
  String get analyticsLongestStreak;

  /// Unit after a rolling number of days; the number itself is shown separately.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{day} other{days}}'**
  String analyticsDayUnit(int count);

  /// After an average rating: 4.2 / 5.
  ///
  /// In en, this message translates to:
  /// **'/ {max}'**
  String analyticsOutOf(int max);

  /// When a tracker has no entries in the period.
  ///
  /// In en, this message translates to:
  /// **'Nothing was logged in this period.'**
  String get analyticsNothingLogged;

  /// A yes/no entry answered yes.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get analyticsDone;

  /// A yes/no entry answered no.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get analyticsNotDone;

  /// A day the user marked as skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped day'**
  String get analyticsSkipped;

  /// Header of the list of chosen options.
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get analyticsOptions;

  /// How often an option was chosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{once} two{twice} other{{count} times}}'**
  String analyticsTimes(int count);

  /// Header of the calendar heatmap.
  ///
  /// In en, this message translates to:
  /// **'Year {year}'**
  String analyticsHeatmap(String year);

  /// Screen reader summary of the heatmap.
  ///
  /// In en, this message translates to:
  /// **'Calendar of {year}: {count, plural, one{1 day logged} other{{count} days logged}}.'**
  String analyticsHeatmapLabel(String year, int count);

  /// Left end of the heatmap legend.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get analyticsLess;

  /// Right end of the heatmap legend.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get analyticsMore;

  /// Header of the entries behind a chart mark.
  ///
  /// In en, this message translates to:
  /// **'Entries, {date}'**
  String analyticsEntriesOf(String date);

  /// When the chosen chart mark has no entries.
  ///
  /// In en, this message translates to:
  /// **'Nothing was logged here.'**
  String get analyticsNoEntriesHere;

  /// Button: stop showing only the entries of one chart mark.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get analyticsShowAll;

  /// Button: show older entries.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get analyticsShowMore;

  /// Screen reader summary of a tracker's chart.
  ///
  /// In en, this message translates to:
  /// **'{name}, {range}: {value}.'**
  String analyticsTrackerChart(String name, String range, String value);

  /// Detail screen of a deleted tracker.
  ///
  /// In en, this message translates to:
  /// **'This tracker no longer exists.'**
  String get analyticsTrackerGone;

  /// No description provided for @arrangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get arrangeTitle;

  /// No description provided for @arrangeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder. Tap the eye to hide or show.'**
  String get arrangeHint;

  /// No description provided for @arrangeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get arrangeDone;

  /// No description provided for @arrangeButton.
  ///
  /// In en, this message translates to:
  /// **'Arrange sections'**
  String get arrangeButton;

  /// No description provided for @arrangeHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get arrangeHidden;

  /// No description provided for @arrangeAllHidden.
  ///
  /// In en, this message translates to:
  /// **'Every section is hidden.'**
  String get arrangeAllHidden;

  /// No description provided for @arrangeHide.
  ///
  /// In en, this message translates to:
  /// **'Hide {name}'**
  String arrangeHide(String name);

  /// No description provided for @arrangeShow.
  ///
  /// In en, this message translates to:
  /// **'Show {name}'**
  String arrangeShow(String name);

  /// No description provided for @arrangeMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get arrangeMoveUp;

  /// No description provided for @arrangeMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get arrangeMoveDown;

  /// No description provided for @arrangeDayStrip.
  ///
  /// In en, this message translates to:
  /// **'Day line'**
  String get arrangeDayStrip;

  /// No description provided for @arrangeAdherence.
  ///
  /// In en, this message translates to:
  /// **'Adherence'**
  String get arrangeAdherence;

  /// No description provided for @arrangeTimers.
  ///
  /// In en, this message translates to:
  /// **'Running timers'**
  String get arrangeTimers;

  /// No description provided for @arrangePlan.
  ///
  /// In en, this message translates to:
  /// **'Plan for today'**
  String get arrangePlan;

  /// No description provided for @arrangeTrackers.
  ///
  /// In en, this message translates to:
  /// **'Trackers'**
  String get arrangeTrackers;

  /// No description provided for @arrangeAppointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get arrangeAppointments;

  /// No description provided for @arrangeQuickNote.
  ///
  /// In en, this message translates to:
  /// **'Quick note'**
  String get arrangeQuickNote;

  /// No description provided for @arrangeSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary sentence'**
  String get arrangeSummary;

  /// No description provided for @arrangeBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Categories and trackers'**
  String get arrangeBreakdown;

  /// No description provided for @arrangeInsights.
  ///
  /// In en, this message translates to:
  /// **'Reports and insights'**
  String get arrangeInsights;

  /// arrange: arrangeTabSections.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get arrangeTabSections;

  /// arrange: arrangeTrackersHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder. The Library follows the same order.'**
  String get arrangeTrackersHint;

  /// No description provided for @autoFillTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill automatically'**
  String get autoFillTitle;

  /// No description provided for @autoFillScreenTime.
  ///
  /// In en, this message translates to:
  /// **'From screen time'**
  String get autoFillScreenTime;

  /// No description provided for @autoFillScreenTimeHint.
  ///
  /// In en, this message translates to:
  /// **'How long you used apps on this phone, every day'**
  String get autoFillScreenTimeHint;

  /// No description provided for @autoFillSleep.
  ///
  /// In en, this message translates to:
  /// **'From your watch’s sleep'**
  String get autoFillSleep;

  /// No description provided for @autoFillSleepHint.
  ///
  /// In en, this message translates to:
  /// **'The sleep your watch sends to Health Connect'**
  String get autoFillSleepHint;

  /// No description provided for @autoFillPrivacyScreenTime.
  ///
  /// In en, this message translates to:
  /// **'The daily total becomes an ordinary entry of this tracker: it is saved, exported, and synced with your account if you have one. App names are never saved. What you log yourself always comes first.'**
  String get autoFillPrivacyScreenTime;

  /// No description provided for @autoFillPrivacySleep.
  ///
  /// In en, this message translates to:
  /// **'Your sleep becomes an ordinary entry of this tracker: it is saved, exported, and synced with your account if you have one. What you log yourself always comes first.'**
  String get autoFillPrivacySleep;

  /// No description provided for @autoFillOfferScreenTime.
  ///
  /// In en, this message translates to:
  /// **'“{name}” can count your phone time by itself'**
  String autoFillOfferScreenTime(String name);

  /// No description provided for @autoFillOfferSleep.
  ///
  /// In en, this message translates to:
  /// **'“{name}” can take your sleep from your watch by itself'**
  String autoFillOfferSleep(String name);

  /// No description provided for @autoFillTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Fill automatically'**
  String get autoFillTurnOn;

  /// No description provided for @autoFillNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get autoFillNotNow;

  /// No description provided for @autoFillStopped.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is not filling automatically'**
  String autoFillStopped(String name);

  /// No description provided for @autoFillOffScreenTime.
  ///
  /// In en, this message translates to:
  /// **'Reading screen time is off on this device.'**
  String get autoFillOffScreenTime;

  /// No description provided for @autoFillOffSleep.
  ///
  /// In en, this message translates to:
  /// **'Reading from Health Connect is off on this device.'**
  String get autoFillOffSleep;

  /// No description provided for @autoFillTurnReadingOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get autoFillTurnReadingOn;

  /// No description provided for @autoFillElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Your Android phone fills this tracker. This device cannot.'**
  String get autoFillElsewhere;

  /// No description provided for @autoFillEmptyScreenTime.
  ///
  /// In en, this message translates to:
  /// **'Android has not recorded any app use yet. Use the phone for a while, then come back.'**
  String get autoFillEmptyScreenTime;

  /// No description provided for @autoFillEmptySleep.
  ///
  /// In en, this message translates to:
  /// **'Health Connect is connected, but it holds no sleep from the last 4 weeks. In Mi Fitness, turn on syncing to Health Connect and allow sleep. Then open Health Connect and check that your sleep shows there.'**
  String get autoFillEmptySleep;

  /// No description provided for @autoFillReadyScreenTime.
  ///
  /// In en, this message translates to:
  /// **'It is updated every time you open the app.'**
  String get autoFillReadyScreenTime;

  /// No description provided for @autoFillReadySleep.
  ///
  /// In en, this message translates to:
  /// **'It is updated every time you open the app. A sleep counts for the day it began on.'**
  String get autoFillReadySleep;

  /// No description provided for @autoFillFailed.
  ///
  /// In en, this message translates to:
  /// **'The values were read but could not be saved.'**
  String get autoFillFailed;

  /// No description provided for @autoFillEntry.
  ///
  /// In en, this message translates to:
  /// **'Filled automatically'**
  String get autoFillEntry;

  /// No description provided for @entryPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get entryPreviousDay;

  /// No description provided for @entryNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get entryNextDay;

  /// No description provided for @entryPickDay.
  ///
  /// In en, this message translates to:
  /// **'Choose a day'**
  String get entryPickDay;

  /// No description provided for @entryToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get entryToday;

  /// No description provided for @entryYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get entryYesterday;

  /// No description provided for @entryPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get entryPreviousMonth;

  /// No description provided for @entryNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get entryNextMonth;

  /// No description provided for @entryDayLogged.
  ///
  /// In en, this message translates to:
  /// **'{day}, has entries'**
  String entryDayLogged(String day);

  /// No description provided for @entryDaySkipped.
  ///
  /// In en, this message translates to:
  /// **'{day}, skipped'**
  String entryDaySkipped(String day);

  /// No description provided for @entryTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get entryTotal;

  /// No description provided for @entryAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get entryAverage;

  /// No description provided for @entryLatestTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get entryLatestTime;

  /// No description provided for @entryCount.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get entryCount;

  /// No description provided for @entryStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get entryStatus;

  /// No description provided for @entryDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get entryDone;

  /// No description provided for @entryNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get entryNotDone;

  /// No description provided for @entryNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get entryNothingYet;

  /// No description provided for @entryGoalAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Goal: {value}'**
  String entryGoalAtLeast(String value);

  /// No description provided for @entryGoalAtMost.
  ///
  /// In en, this message translates to:
  /// **'Limit: {value}'**
  String entryGoalAtMost(String value);

  /// No description provided for @entryGoalBetween.
  ///
  /// In en, this message translates to:
  /// **'Goal: {lower} to {upper}'**
  String entryGoalBetween(String lower, String upper);

  /// No description provided for @entryGoalAfter.
  ///
  /// In en, this message translates to:
  /// **'Goal: {time} or later'**
  String entryGoalAfter(String time);

  /// No description provided for @entryGoalBefore.
  ///
  /// In en, this message translates to:
  /// **'Goal: {time} or earlier'**
  String entryGoalBefore(String time);

  /// No description provided for @entryListTitle.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get entryListTitle;

  /// No description provided for @entryEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing an entry'**
  String get entryEditing;

  /// No description provided for @entryEditRow.
  ///
  /// In en, this message translates to:
  /// **'Edit entry: {value}'**
  String entryEditRow(String value);

  /// No description provided for @entrySaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get entrySaveChanges;

  /// No description provided for @entryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get entryDeleted;

  /// No description provided for @entrySkipDay.
  ///
  /// In en, this message translates to:
  /// **'Skip this day'**
  String get entrySkipDay;

  /// No description provided for @entrySkippedNote.
  ///
  /// In en, this message translates to:
  /// **'This day is skipped and does not count.'**
  String get entrySkippedNote;

  /// No description provided for @entryUndoSkip.
  ///
  /// In en, this message translates to:
  /// **'Undo skip'**
  String get entryUndoSkip;

  /// No description provided for @entryAddValue.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get entryAddValue;

  /// No description provided for @entryClearValue.
  ///
  /// In en, this message translates to:
  /// **'Clear {field}'**
  String entryClearValue(String field);

  /// No description provided for @entryYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get entryYes;

  /// No description provided for @entryNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get entryNo;

  /// No description provided for @entryStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get entryStart;

  /// No description provided for @entryEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get entryEnd;

  /// No description provided for @entryHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get entryHours;

  /// No description provided for @entryMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get entryMinutes;

  /// No description provided for @entryPeriod.
  ///
  /// In en, this message translates to:
  /// **'AM or PM'**
  String get entryPeriod;

  /// No description provided for @entryWheels.
  ///
  /// In en, this message translates to:
  /// **'Wheels'**
  String get entryWheels;

  /// No description provided for @entryKeypad.
  ///
  /// In en, this message translates to:
  /// **'Keypad'**
  String get entryKeypad;

  /// No description provided for @entryPadDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get entryPadDelete;

  /// No description provided for @entryPadPoint.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get entryPadPoint;

  /// No description provided for @entryIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase {field}'**
  String entryIncrease(String field);

  /// No description provided for @entryDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease {field}'**
  String entryDecrease(String field);

  /// No description provided for @entryTypeNumber.
  ///
  /// In en, this message translates to:
  /// **'Type {field}'**
  String entryTypeNumber(String field);

  /// No description provided for @entryRangeAhead.
  ///
  /// In en, this message translates to:
  /// **'This time has not come yet. Choose an earlier time or day.'**
  String get entryRangeAhead;

  /// No description provided for @entryRangeEmpty.
  ///
  /// In en, this message translates to:
  /// **'The start and end are the same.'**
  String get entryRangeEmpty;

  /// No description provided for @entryRatingOf.
  ///
  /// In en, this message translates to:
  /// **'{value} of {max}'**
  String entryRatingOf(int value, int max);

  /// No description provided for @entryTextHint.
  ///
  /// In en, this message translates to:
  /// **'Write here'**
  String get entryTextHint;

  /// No description provided for @entryTimerStart.
  ///
  /// In en, this message translates to:
  /// **'Start timer'**
  String get entryTimerStart;

  /// No description provided for @entryTimerRunning.
  ///
  /// In en, this message translates to:
  /// **'Timer running'**
  String get entryTimerRunning;

  /// No description provided for @entryTimerPaused.
  ///
  /// In en, this message translates to:
  /// **'Timer paused'**
  String get entryTimerPaused;

  /// No description provided for @entryTimerStartedAt.
  ///
  /// In en, this message translates to:
  /// **'Started at {time}'**
  String entryTimerStartedAt(String time);

  /// No description provided for @entryTimerPausedAt.
  ///
  /// In en, this message translates to:
  /// **'Paused at {time}'**
  String entryTimerPausedAt(String time);

  /// No description provided for @entryTimerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get entryTimerPause;

  /// No description provided for @entryTimerResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get entryTimerResume;

  /// No description provided for @entryTimerFinish.
  ///
  /// In en, this message translates to:
  /// **'Hold to finish'**
  String get entryTimerFinish;

  /// No description provided for @entryTimerKeepHolding.
  ///
  /// In en, this message translates to:
  /// **'Keep holding to finish'**
  String get entryTimerKeepHolding;

  /// No description provided for @entryTimerFinishAction.
  ///
  /// In en, this message translates to:
  /// **'Finish the timer'**
  String get entryTimerFinishAction;

  /// No description provided for @entryTimerDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get entryTimerDiscard;

  /// No description provided for @entryTimerDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Timer discarded'**
  String get entryTimerDiscarded;

  /// No description provided for @entryTimerLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged {duration} to {tracker}'**
  String entryTimerLogged(String duration, String tracker);

  /// No description provided for @entryTimerReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'This day has an entry'**
  String get entryTimerReplaceTitle;

  /// No description provided for @entryTimerReplaceNote.
  ///
  /// In en, this message translates to:
  /// **'{tracker} keeps one entry per day, now {value}. A finished timer replaces it.'**
  String entryTimerReplaceNote(String tracker, String value);

  /// No description provided for @entryTimerWillReplace.
  ///
  /// In en, this message translates to:
  /// **'This day already has {value}. Finishing replaces it.'**
  String entryTimerWillReplace(String value);

  /// No description provided for @entryTimerStartAnyway.
  ///
  /// In en, this message translates to:
  /// **'Start anyway'**
  String get entryTimerStartAnyway;

  /// No description provided for @entryAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get entryAddTitle;

  /// No description provided for @entryAddCaption.
  ///
  /// In en, this message translates to:
  /// **'Log to a tracker'**
  String get entryAddCaption;

  /// No description provided for @entryAddSearch.
  ///
  /// In en, this message translates to:
  /// **'Search trackers'**
  String get entryAddSearch;

  /// No description provided for @entryAddNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No tracker has this name.'**
  String get entryAddNoMatch;

  /// No description provided for @entryAddEmpty.
  ///
  /// In en, this message translates to:
  /// **'Create a tracker to start logging.'**
  String get entryAddEmpty;

  /// No description provided for @entryAddNewTracker.
  ///
  /// In en, this message translates to:
  /// **'New tracker'**
  String get entryAddNewTracker;

  /// No description provided for @entryAddLogTo.
  ///
  /// In en, this message translates to:
  /// **'Log to {tracker}'**
  String entryAddLogTo(String tracker);

  /// No description provided for @entryAddLogToDone.
  ///
  /// In en, this message translates to:
  /// **'Log to {tracker}, done today'**
  String entryAddLogToDone(String tracker);

  /// No description provided for @entryAddLogToTiming.
  ///
  /// In en, this message translates to:
  /// **'Log to {tracker}, timer live'**
  String entryAddLogToTiming(String tracker);

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep and heart rate'**
  String get healthTitle;

  /// No description provided for @healthSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get healthSleep;

  /// No description provided for @healthHeart.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get healthHeart;

  /// No description provided for @healthSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read from Health Connect'**
  String get healthSwitch;

  /// No description provided for @healthSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Data from your watch'**
  String get healthSwitchHint;

  /// No description provided for @healthExplanation.
  ///
  /// In en, this message translates to:
  /// **'Disciline only reads sleep and heart rate from Health Connect, to show them to you under Analytics. It writes nothing there, and this data stays on your device: it is not saved, exported or synced, except the sleep of a tracker that you set to fill from your watch. For a Redmi watch, turn on syncing to Health Connect in Mi Fitness. To withdraw the permission, open Health Connect.'**
  String get healthExplanation;

  /// No description provided for @healthConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected.'**
  String get healthConnected;

  /// No description provided for @healthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Health Connect cannot be used on this device.'**
  String get healthUnavailable;

  /// No description provided for @healthNeedsInstall.
  ///
  /// In en, this message translates to:
  /// **'Health Connect needs to be installed or updated first.'**
  String get healthNeedsInstall;

  /// No description provided for @healthNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Reading is not allowed. If no permission screen appears, open Health Connect and allow Disciline there.'**
  String get healthNeedsPermission;

  /// No description provided for @healthRefused.
  ///
  /// In en, this message translates to:
  /// **'Reading is still not allowed, and Android may not ask again. Open Health Connect, choose Disciline under app permissions, and allow reading sleep and heart rate.'**
  String get healthRefused;

  /// No description provided for @healthOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Health Connect'**
  String get healthOpenSettings;

  /// No description provided for @healthFailed.
  ///
  /// In en, this message translates to:
  /// **'The data could not be read.'**
  String get healthFailed;

  /// No description provided for @healthSleepDenied.
  ///
  /// In en, this message translates to:
  /// **'Reading sleep is not allowed.'**
  String get healthSleepDenied;

  /// No description provided for @healthHeartDenied.
  ///
  /// In en, this message translates to:
  /// **'Reading heart rate is not allowed.'**
  String get healthHeartDenied;

  /// No description provided for @healthAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow reading'**
  String get healthAllow;

  /// No description provided for @healthInstall.
  ///
  /// In en, this message translates to:
  /// **'Install or update'**
  String get healthInstall;

  /// No description provided for @healthRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get healthRetry;

  /// No description provided for @healthNoSleep.
  ///
  /// In en, this message translates to:
  /// **'No sleep recorded in the last 7 days.'**
  String get healthNoSleep;

  /// No description provided for @healthNoHeart.
  ///
  /// In en, this message translates to:
  /// **'No heart rate recorded in the last 7 days.'**
  String get healthNoHeart;

  /// No description provided for @healthNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get healthNoData;

  /// No description provided for @healthSleepChart.
  ///
  /// In en, this message translates to:
  /// **'Time asleep over the last 7 days'**
  String get healthSleepChart;

  /// No description provided for @healthHeartChart.
  ///
  /// In en, this message translates to:
  /// **'Average heart rate over the last 7 days'**
  String get healthHeartChart;

  /// No description provided for @healthDayNote.
  ///
  /// In en, this message translates to:
  /// **'A sleep counts for the day it began on. A day starts at the hour set in Settings.'**
  String get healthDayNote;

  /// No description provided for @healthSleepOn.
  ///
  /// In en, this message translates to:
  /// **'Sleep · {day}'**
  String healthSleepOn(String day);

  /// No description provided for @healthHeartOn.
  ///
  /// In en, this message translates to:
  /// **'Average heart rate · {day}'**
  String healthHeartOn(String day);

  /// No description provided for @healthRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String healthRange(String from, String to);

  /// No description provided for @healthJoin.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get healthJoin;

  /// No description provided for @healthBpm.
  ///
  /// In en, this message translates to:
  /// **'{value} bpm'**
  String healthBpm(String value);

  /// No description provided for @healthMinMax.
  ///
  /// In en, this message translates to:
  /// **'Lowest {min} · highest {max}'**
  String healthMinMax(String min, String max);

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Beyond this period'**
  String get insightsTitle;

  /// No description provided for @insightsTrend.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get insightsTrend;

  /// No description provided for @insightsRhythm.
  ///
  /// In en, this message translates to:
  /// **'Rhythm'**
  String get insightsRhythm;

  /// No description provided for @insightsRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get insightsRecords;

  /// No description provided for @insightsRelations.
  ///
  /// In en, this message translates to:
  /// **'Relations'**
  String get insightsRelations;

  /// No description provided for @insightsRelation.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get insightsRelation;

  /// No description provided for @insightsCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get insightsCompare;

  /// No description provided for @insightsCompareLine.
  ///
  /// In en, this message translates to:
  /// **'Any two periods beside each other'**
  String get insightsCompareLine;

  /// No description provided for @insightsTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get insightsTasks;

  /// No description provided for @insightsLater.
  ///
  /// In en, this message translates to:
  /// **'Needs a few more weeks'**
  String get insightsLater;

  /// No description provided for @insightsRising.
  ///
  /// In en, this message translates to:
  /// **'Rising'**
  String get insightsRising;

  /// No description provided for @insightsFalling.
  ///
  /// In en, this message translates to:
  /// **'Falling'**
  String get insightsFalling;

  /// No description provided for @insightsSteady.
  ///
  /// In en, this message translates to:
  /// **'Steady'**
  String get insightsSteady;

  /// No description provided for @insightsEven.
  ///
  /// In en, this message translates to:
  /// **'Much the same every day'**
  String get insightsEven;

  /// No description provided for @insightsHardest.
  ///
  /// In en, this message translates to:
  /// **'{day} is the hardest'**
  String insightsHardest(String day);

  /// No description provided for @insightsStrongest.
  ///
  /// In en, this message translates to:
  /// **'{day} is the strongest'**
  String insightsStrongest(String day);

  /// No description provided for @insightsDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String insightsDays(int count);

  /// No description provided for @insightsShareOfDays.
  ///
  /// In en, this message translates to:
  /// **'{percent} of days'**
  String insightsShareOfDays(String percent);

  /// No description provided for @insightsLastWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The last week} other{The last {count} weeks}}'**
  String insightsLastWeeks(int count);

  /// No description provided for @insightsSlight.
  ///
  /// In en, this message translates to:
  /// **'slight'**
  String get insightsSlight;

  /// No description provided for @insightsClear.
  ///
  /// In en, this message translates to:
  /// **'clear'**
  String get insightsClear;

  /// No description provided for @insightsStrong.
  ///
  /// In en, this message translates to:
  /// **'strong'**
  String get insightsStrong;

  /// No description provided for @insightsNoRecords.
  ///
  /// In en, this message translates to:
  /// **'Records appear once there is something to compare with: about a week of entries.'**
  String get insightsNoRecords;

  /// No description provided for @insightsRecordsNote.
  ///
  /// In en, this message translates to:
  /// **'Of equal days, the first one holds the record. Amounts in an older unit are not counted.'**
  String get insightsRecordsNote;

  /// No description provided for @insightsBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day'**
  String get insightsBestDay;

  /// No description provided for @insightsLowestDay.
  ///
  /// In en, this message translates to:
  /// **'Lowest day'**
  String get insightsLowestDay;

  /// No description provided for @insightsBestWeek.
  ///
  /// In en, this message translates to:
  /// **'Best week'**
  String get insightsBestWeek;

  /// No description provided for @insightsLongestRun.
  ///
  /// In en, this message translates to:
  /// **'Longest run'**
  String get insightsLongestRun;

  /// No description provided for @insightsLongestSession.
  ///
  /// In en, this message translates to:
  /// **'Longest session'**
  String get insightsLongestSession;

  /// No description provided for @insightsTimesInARow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Once} other{{count} in a row}}'**
  String insightsTimesInARow(int count);

  /// No description provided for @insightsEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get insightsEverything;

  /// No description provided for @insightsWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Days of the week'**
  String get insightsWeekdays;

  /// No description provided for @insightsWeekdaysLater.
  ///
  /// In en, this message translates to:
  /// **'After three weeks, the days of the week can be compared here.'**
  String get insightsWeekdaysLater;

  /// No description provided for @insightsNoWeekday.
  ///
  /// In en, this message translates to:
  /// **'No day of the week truly stands out.'**
  String get insightsNoWeekday;

  /// No description provided for @insightsWeekdayWeak.
  ///
  /// In en, this message translates to:
  /// **'{day} stands out as the lowest: {value}, where other days average {rest}.'**
  String insightsWeekdayWeak(String day, String value, String rest);

  /// No description provided for @insightsWeekdayStrong.
  ///
  /// In en, this message translates to:
  /// **'{day} stands out as the highest: {value}, where other days average {rest}.'**
  String insightsWeekdayStrong(String day, String value, String rest);

  /// No description provided for @insightsHoursOf.
  ///
  /// In en, this message translates to:
  /// **'Hours of the day'**
  String get insightsHoursOf;

  /// No description provided for @insightsHoursLogged.
  ///
  /// In en, this message translates to:
  /// **'When you log'**
  String get insightsHoursLogged;

  /// No description provided for @insightsHoursLater.
  ///
  /// In en, this message translates to:
  /// **'Ten entries over a week are enough to see the hours here.'**
  String get insightsHoursLater;

  /// No description provided for @insightsNoHour.
  ///
  /// In en, this message translates to:
  /// **'It is spread over the day, with no hours that stand out.'**
  String get insightsNoHour;

  /// No description provided for @insightsPeak.
  ///
  /// In en, this message translates to:
  /// **'{percent} falls in {hours}.'**
  String insightsPeak(String percent, String hours);

  /// No description provided for @insightsLoggedNote.
  ///
  /// In en, this message translates to:
  /// **'This is when entries were logged, which is not always when it was done.'**
  String get insightsLoggedNote;

  /// No description provided for @insightsNoRelations.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Nothing certain yet. Two trackers are compared once they share {count} days, and only what is unlikely to be chance is shown.}}'**
  String insightsNoRelations(int count);

  /// No description provided for @insightsNotACause.
  ///
  /// In en, this message translates to:
  /// **'Two things that move together are not proof that one causes the other. Something else may move both.'**
  String get insightsNotACause;

  /// No description provided for @insightsPair.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String insightsPair(String first, String second);

  /// No description provided for @insightsPairNext.
  ///
  /// In en, this message translates to:
  /// **'{first}, and {second} the day after'**
  String insightsPairNext(String first, String second);

  /// No description provided for @insightsLink.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{A {strength} link over 1 day} other{A {strength} link over {count} days}}'**
  String insightsLink(int count, String strength);

  /// No description provided for @insightsOtherDays.
  ///
  /// In en, this message translates to:
  /// **'On the other days'**
  String get insightsOtherDays;

  /// No description provided for @insightsWithMore.
  ///
  /// In en, this message translates to:
  /// **'On days with more {name}'**
  String insightsWithMore(String name);

  /// No description provided for @insightsWithDone.
  ///
  /// In en, this message translates to:
  /// **'On days with {name} done'**
  String insightsWithDone(String name);

  /// No description provided for @insightsWithLater.
  ///
  /// In en, this message translates to:
  /// **'On days with a later {name}'**
  String insightsWithLater(String name);

  /// No description provided for @insightsAfterMore.
  ///
  /// In en, this message translates to:
  /// **'After days with more {name}'**
  String insightsAfterMore(String name);

  /// No description provided for @insightsAfterDone.
  ///
  /// In en, this message translates to:
  /// **'After days with {name} done'**
  String insightsAfterDone(String name);

  /// No description provided for @insightsAfterLater.
  ///
  /// In en, this message translates to:
  /// **'After days with a later {name}'**
  String insightsAfterLater(String name);

  /// No description provided for @insightsDaysBehind.
  ///
  /// In en, this message translates to:
  /// **'The days behind it'**
  String get insightsDaysBehind;

  /// No description provided for @insightsRelationGone.
  ///
  /// In en, this message translates to:
  /// **'The latest entries no longer support this relation.'**
  String get insightsRelationGone;

  /// No description provided for @insightsRelationHow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Read from the last {count} days. Days with nothing logged at all are left out, and so is what both owe to rising or falling over the months.}}'**
  String insightsRelationHow(int count);

  /// No description provided for @insightsWeekByWeek.
  ///
  /// In en, this message translates to:
  /// **'Adherence, week by week'**
  String get insightsWeekByWeek;

  /// No description provided for @insightsTrendLater.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{A direction is named after {count} weeks.}}'**
  String insightsTrendLater(int count);

  /// No description provided for @insightsTrendUp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Rising, by about 1 point over these weeks.} other{Rising, by about {count} points over these weeks.}}'**
  String insightsTrendUp(int count);

  /// No description provided for @insightsTrendDown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Falling, by about 1 point over these weeks.} other{Falling, by about {count} points over these weeks.}}'**
  String insightsTrendDown(int count);

  /// No description provided for @insightsTrendSteady.
  ///
  /// In en, this message translates to:
  /// **'Weeks go up and down, with no clear direction.'**
  String get insightsTrendSteady;

  /// No description provided for @insightsRunning.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get insightsRunning;

  /// No description provided for @insightsSince.
  ///
  /// In en, this message translates to:
  /// **'Since {day}'**
  String insightsSince(String day);

  /// No description provided for @insightsReturning.
  ///
  /// In en, this message translates to:
  /// **'Back after a miss'**
  String get insightsReturning;

  /// No description provided for @insightsReturningNote.
  ///
  /// In en, this message translates to:
  /// **'How often the goal was met again at the very next chance.'**
  String get insightsReturningNote;

  /// No description provided for @insightsReturned.
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole} times at the next chance'**
  String insightsReturned(int part, int whole);

  /// No description provided for @insightsReturnDays.
  ///
  /// In en, this message translates to:
  /// **'The days you came back'**
  String get insightsReturnDays;

  /// No description provided for @insightsFirstPeriod.
  ///
  /// In en, this message translates to:
  /// **'First period'**
  String get insightsFirstPeriod;

  /// No description provided for @insightsSecondPeriod.
  ///
  /// In en, this message translates to:
  /// **'Second period'**
  String get insightsSecondPeriod;

  /// No description provided for @insightsAnyDays.
  ///
  /// In en, this message translates to:
  /// **'Any days'**
  String get insightsAnyDays;

  /// No description provided for @insightsPickStart.
  ///
  /// In en, this message translates to:
  /// **'Choose the first day'**
  String get insightsPickStart;

  /// No description provided for @insightsPickEnd.
  ///
  /// In en, this message translates to:
  /// **'Choose the last day'**
  String get insightsPickEnd;

  /// No description provided for @insightsOtherLength.
  ///
  /// In en, this message translates to:
  /// **'The two periods are not equally long, so compare averages rather than totals.'**
  String get insightsOtherLength;

  /// No description provided for @insightsGoalChanged.
  ///
  /// In en, this message translates to:
  /// **'* The goal or its days changed between the two periods.'**
  String get insightsGoalChanged;

  /// No description provided for @insightsPoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{change} point} other{{change} points}}'**
  String insightsPoints(int count, String change);

  /// No description provided for @insightsNoChange.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get insightsNoChange;

  /// No description provided for @insightsGoalsMet.
  ///
  /// In en, this message translates to:
  /// **'Goals met'**
  String get insightsGoalsMet;

  /// No description provided for @insightsTasksOnDay.
  ///
  /// In en, this message translates to:
  /// **'Tasks on their day'**
  String get insightsTasksOnDay;

  /// No description provided for @insightsPerDay.
  ///
  /// In en, this message translates to:
  /// **'On a logged day'**
  String get insightsPerDay;

  /// No description provided for @insightsTasksApart.
  ///
  /// In en, this message translates to:
  /// **'Tasks are counted on their own and do not enter overall adherence.'**
  String get insightsTasksApart;

  /// No description provided for @insightsOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'Finished on the day it was planned for'**
  String get insightsOnTheDay;

  /// No description provided for @insightsOfPlanned.
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole}'**
  String insightsOfPlanned(int part, int whole);

  /// No description provided for @insightsOfCount.
  ///
  /// In en, this message translates to:
  /// **'of {whole}'**
  String insightsOfCount(int whole);

  /// No description provided for @insightsNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No tasks were planned in this period.'**
  String get insightsNoPlan;

  /// No description provided for @insightsDeadlinesKept.
  ///
  /// In en, this message translates to:
  /// **'Deadlines kept'**
  String get insightsDeadlinesKept;

  /// No description provided for @insightsDeadlinesMissed.
  ///
  /// In en, this message translates to:
  /// **'Deadlines missed'**
  String get insightsDeadlinesMissed;

  /// No description provided for @insightsTimesEstimate.
  ///
  /// In en, this message translates to:
  /// **'Actual over estimate'**
  String get insightsTimesEstimate;

  /// No description provided for @insightsEstimatesFit.
  ///
  /// In en, this message translates to:
  /// **'The typical task takes about as long as you expect.'**
  String get insightsEstimatesFit;

  /// No description provided for @insightsEstimatesShort.
  ///
  /// In en, this message translates to:
  /// **'The typical task takes {percent}% longer than you expect.'**
  String insightsEstimatesShort(String percent);

  /// No description provided for @insightsEstimatesLong.
  ///
  /// In en, this message translates to:
  /// **'The typical task takes {percent}% less time than you expect.'**
  String insightsEstimatesLong(String percent);

  /// No description provided for @insightsEstimated.
  ///
  /// In en, this message translates to:
  /// **'Actual time and estimate'**
  String get insightsEstimated;

  /// No description provided for @insightsActualOf.
  ///
  /// In en, this message translates to:
  /// **'{actual} / {estimate}'**
  String insightsActualOf(String actual, String estimate);

  /// No description provided for @insightsSlipped.
  ///
  /// In en, this message translates to:
  /// **'Not finished on the day'**
  String get insightsSlipped;

  /// No description provided for @insightsFinished.
  ///
  /// In en, this message translates to:
  /// **'All finished tasks'**
  String get insightsFinished;

  /// No description provided for @insightsTaskDone.
  ///
  /// In en, this message translates to:
  /// **'Done {day}'**
  String insightsTaskDone(String day);

  /// No description provided for @insightsTaskDue.
  ///
  /// In en, this message translates to:
  /// **'Due {day}'**
  String insightsTaskDue(String day);

  /// No description provided for @introDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day on one line'**
  String get introDayTitle;

  /// No description provided for @introDayBody.
  ///
  /// In en, this message translates to:
  /// **'What you did and what you planned, side by side, from morning to night.'**
  String get introDayBody;

  /// No description provided for @introTrackTitle.
  ///
  /// In en, this message translates to:
  /// **'Track what you choose'**
  String get introTrackTitle;

  /// No description provided for @introTrackBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is set up for you. Create your own trackers with their fields and goals.'**
  String get introTrackBody;

  /// No description provided for @introOwnTitle.
  ///
  /// In en, this message translates to:
  /// **'It stays with you'**
  String get introOwnTitle;

  /// No description provided for @introOwnBody.
  ///
  /// In en, this message translates to:
  /// **'Everything is kept on this device, and you can export a copy at any time.'**
  String get introOwnBody;

  /// No description provided for @introExampleStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get introExampleStudy;

  /// No description provided for @introExampleWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get introExampleWater;

  /// No description provided for @introExampleSport.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get introExampleSport;

  /// No description provided for @introSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get introSkip;

  /// No description provided for @introNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get introNext;

  /// No description provided for @introStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get introStart;

  /// No description provided for @introPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String introPage(int page, int count);

  /// Name of the tasks part of the Library.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get libraryTasks;

  /// Name of the notes part of the Library.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get libraryNotes;

  /// No description provided for @notesNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get notesNew;

  /// No description provided for @notesNewDrawing.
  ///
  /// In en, this message translates to:
  /// **'New drawing'**
  String get notesNewDrawing;

  /// No description provided for @notesUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get notesUntitled;

  /// No description provided for @notesUntitledDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get notesUntitledDrawing;

  /// No description provided for @notesGone.
  ///
  /// In en, this message translates to:
  /// **'This note no longer exists.'**
  String get notesGone;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesTitle;

  /// No description provided for @notesText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get notesText;

  /// No description provided for @notesTextHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note'**
  String get notesTextHint;

  /// No description provided for @notesMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get notesMore;

  /// No description provided for @notesRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get notesRedo;

  /// No description provided for @notesTick.
  ///
  /// In en, this message translates to:
  /// **'Mark as done: {text}'**
  String notesTick(String text);

  /// No description provided for @notesChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get notesChecklist;

  /// No description provided for @notesHeading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get notesHeading;

  /// No description provided for @notesBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get notesBold;

  /// No description provided for @notesItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get notesItalic;

  /// No description provided for @notesUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get notesUnderline;

  /// No description provided for @notesHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get notesHighlight;

  /// No description provided for @notesBullets.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get notesBullets;

  /// No description provided for @notesNumbers.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get notesNumbers;

  /// No description provided for @notesMakeTask.
  ///
  /// In en, this message translates to:
  /// **'Make a task of this line'**
  String get notesMakeTask;

  /// No description provided for @notesTaskMade.
  ///
  /// In en, this message translates to:
  /// **'Added to tasks: {title}'**
  String notesTaskMade(String title);

  /// No description provided for @notesDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get notesDraw;

  /// No description provided for @notesType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get notesType;

  /// No description provided for @notesPen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get notesPen;

  /// No description provided for @notesHighlighter.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get notesHighlighter;

  /// No description provided for @notesEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get notesEraser;

  /// No description provided for @notesLasso.
  ///
  /// In en, this message translates to:
  /// **'Select ink'**
  String get notesLasso;

  /// No description provided for @notesLassoHint.
  ///
  /// In en, this message translates to:
  /// **'Circle the ink to select it'**
  String get notesLassoHint;

  /// No description provided for @notesCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get notesCopy;

  /// No description provided for @notesCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get notesCut;

  /// No description provided for @notesPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get notesPaste;

  /// No description provided for @notesSelectAllText.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get notesSelectAllText;

  /// No description provided for @notesThin.
  ///
  /// In en, this message translates to:
  /// **'Thin'**
  String get notesThin;

  /// No description provided for @notesMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get notesMedium;

  /// No description provided for @notesThick.
  ///
  /// In en, this message translates to:
  /// **'Thick'**
  String get notesThick;

  /// No description provided for @notesInkColor.
  ///
  /// In en, this message translates to:
  /// **'Color {number}'**
  String notesInkColor(String number);

  /// No description provided for @notesEraseParts.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get notesEraseParts;

  /// No description provided for @notesEraseStrokes.
  ///
  /// In en, this message translates to:
  /// **'Whole line'**
  String get notesEraseStrokes;

  /// No description provided for @notesFingerDraws.
  ///
  /// In en, this message translates to:
  /// **'Draw with a finger'**
  String get notesFingerDraws;

  /// No description provided for @notesDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing area'**
  String get notesDrawing;

  /// No description provided for @notesDrawingUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This drawing was made with a newer version of the app. It is kept as it is.'**
  String get notesDrawingUnreadable;

  /// No description provided for @notesPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get notesPicture;

  /// No description provided for @notesPictureMissing.
  ///
  /// In en, this message translates to:
  /// **'This picture is not on this device'**
  String get notesPictureMissing;

  /// No description provided for @notesPictureInsert.
  ///
  /// In en, this message translates to:
  /// **'Add pictures'**
  String get notesPictureInsert;

  /// No description provided for @notesPictureRetry.
  ///
  /// In en, this message translates to:
  /// **'Choose again'**
  String get notesPictureRetry;

  /// No description provided for @notesPictureUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get notesPictureUp;

  /// No description provided for @notesPictureDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get notesPictureDown;

  /// No description provided for @notesPictureFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One picture could not be added} other{{count} pictures could not be added}}'**
  String notesPictureFailed(int count);

  /// No description provided for @notesWholePage.
  ///
  /// In en, this message translates to:
  /// **'Whole page'**
  String get notesWholePage;

  /// No description provided for @notesClearDrawing.
  ///
  /// In en, this message translates to:
  /// **'Clear the drawing'**
  String get notesClearDrawing;

  /// No description provided for @notesPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get notesPaper;

  /// No description provided for @notesPaperDark.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get notesPaperDark;

  /// No description provided for @notesPaperLight.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get notesPaperLight;

  /// No description provided for @notesPaperBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get notesPaperBlank;

  /// No description provided for @notesPaperRuled.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get notesPaperRuled;

  /// No description provided for @notesPaperGrid.
  ///
  /// In en, this message translates to:
  /// **'Squares'**
  String get notesPaperGrid;

  /// No description provided for @notesPaperDotted.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get notesPaperDotted;

  /// No description provided for @notesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get notesSearch;

  /// No description provided for @notesSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get notesSearchClear;

  /// No description provided for @notesView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get notesView;

  /// No description provided for @notesViewSheets.
  ///
  /// In en, this message translates to:
  /// **'Sheets'**
  String get notesViewSheets;

  /// No description provided for @notesViewRows.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get notesViewRows;

  /// No description provided for @notesSort.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get notesSort;

  /// No description provided for @notesSortEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get notesSortEdited;

  /// No description provided for @notesSortCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get notesSortCreated;

  /// No description provided for @notesSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesSortTitle;

  /// No description provided for @notesShelfArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get notesShelfArchive;

  /// No description provided for @notesShelfDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get notesShelfDeleted;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Write or draw the first one.'**
  String get notesEmpty;

  /// No description provided for @notesEmptyFolder.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty.'**
  String get notesEmptyFolder;

  /// No description provided for @notesEmptySearch.
  ///
  /// In en, this message translates to:
  /// **'No note matches the search.'**
  String get notesEmptySearch;

  /// No description provided for @notesEmptyArchive.
  ///
  /// In en, this message translates to:
  /// **'The archive is empty.'**
  String get notesEmptyArchive;

  /// No description provided for @notesEmptyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted in the last 30 days.'**
  String get notesEmptyDeleted;

  /// No description provided for @notesFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get notesFolders;

  /// No description provided for @notesFoldersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No folders yet.'**
  String get notesFoldersEmpty;

  /// No description provided for @notesFolderAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notesFolderAll;

  /// No description provided for @notesFolderNone.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get notesFolderNone;

  /// No description provided for @notesFolderNew.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get notesFolderNew;

  /// No description provided for @notesFolderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get notesFolderName;

  /// No description provided for @notesFolderNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Write a name.'**
  String get notesFolderNameMissing;

  /// No description provided for @notesFolderRename.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get notesFolderRename;

  /// No description provided for @notesFolderEditNamed.
  ///
  /// In en, this message translates to:
  /// **'Edit the folder {name}'**
  String notesFolderEditNamed(String name);

  /// No description provided for @notesFolderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete folder, keep its notes'**
  String get notesFolderDelete;

  /// No description provided for @notesFolderDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Deleted the folder {name}'**
  String notesFolderDeletedToast(String name);

  /// No description provided for @notesFolderCount.
  ///
  /// In en, this message translates to:
  /// **'{name}, {count, plural, =1{1 note} other{{count} notes}}'**
  String notesFolderCount(int count, String name);

  /// No description provided for @notesMoveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get notesMoveToFolder;

  /// No description provided for @notesActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get notesActions;

  /// No description provided for @notesSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get notesSelect;

  /// No description provided for @notesSelectSeveral.
  ///
  /// In en, this message translates to:
  /// **'Select several'**
  String get notesSelectSeveral;

  /// No description provided for @notesSelectAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notesSelectAll;

  /// No description provided for @notesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None selected} =1{1 selected} other{{count} selected}}'**
  String notesSelected(int count);

  /// No description provided for @notesSelectionClose.
  ///
  /// In en, this message translates to:
  /// **'End the selection'**
  String get notesSelectionClose;

  /// No description provided for @notesPin.
  ///
  /// In en, this message translates to:
  /// **'Pin to the top'**
  String get notesPin;

  /// No description provided for @notesUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get notesUnpin;

  /// No description provided for @notesTilePinned.
  ///
  /// In en, this message translates to:
  /// **'{title}, pinned, {when}'**
  String notesTilePinned(String title, String when);

  /// No description provided for @notesArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get notesArchive;

  /// No description provided for @notesUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Take out of the archive'**
  String get notesUnarchive;

  /// No description provided for @notesColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get notesColor;

  /// No description provided for @notesColorNone.
  ///
  /// In en, this message translates to:
  /// **'No color'**
  String get notesColorNone;

  /// No description provided for @notesTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get notesTags;

  /// No description provided for @notesSavePicture.
  ///
  /// In en, this message translates to:
  /// **'Save as a picture'**
  String get notesSavePicture;

  /// No description provided for @notesSavePdf.
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get notesSavePdf;

  /// No description provided for @notesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved'**
  String get notesSaveFailed;

  /// No description provided for @notesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get notesTryAgain;

  /// No description provided for @notesLinkedHere.
  ///
  /// In en, this message translates to:
  /// **'Linked notes'**
  String get notesLinkedHere;

  /// No description provided for @notesLink.
  ///
  /// In en, this message translates to:
  /// **'Link to'**
  String get notesLink;

  /// No description provided for @notesLinkDay.
  ///
  /// In en, this message translates to:
  /// **'A day'**
  String get notesLinkDay;

  /// No description provided for @notesUnlinkDay.
  ///
  /// In en, this message translates to:
  /// **'Remove the link to the day'**
  String get notesUnlinkDay;

  /// No description provided for @notesLinkSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tasks and trackers'**
  String get notesLinkSearch;

  /// No description provided for @notesLinkNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches the search.'**
  String get notesLinkNothing;

  /// No description provided for @notesPinnedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Pinned: {title}} other{{count} notes pinned}}'**
  String notesPinnedToast(int count, String title);

  /// No description provided for @notesUnpinnedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Unpinned: {title}} other{{count} notes unpinned}}'**
  String notesUnpinnedToast(int count, String title);

  /// No description provided for @notesArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Archived: {title}} other{{count} notes archived}}'**
  String notesArchivedToast(int count, String title);

  /// No description provided for @notesUnarchivedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Out of the archive: {title}} other{{count} notes taken out of the archive}}'**
  String notesUnarchivedToast(int count, String title);

  /// No description provided for @notesMovedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Moved {title} to {folder}} other{{count} notes moved to {folder}}}'**
  String notesMovedToast(int count, String title, String folder);

  /// No description provided for @notesMovedOutToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Moved {title} out of its folder} other{{count} notes moved out of their folders}}'**
  String notesMovedOutToast(int count, String title);

  /// No description provided for @notesColoredToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Color changed: {title}} other{Color of {count} notes changed}}'**
  String notesColoredToast(int count, String title);

  /// No description provided for @notesTaggedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Tags changed: {title}} other{Tags of {count} notes changed}}'**
  String notesTaggedToast(int count, String title);

  /// No description provided for @notesDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted: {title}} other{{count} notes deleted}}'**
  String notesDeletedToast(int count, String title);

  /// No description provided for @notesLinkedToast.
  ///
  /// In en, this message translates to:
  /// **'Linked: {title}'**
  String notesLinkedToast(String title);

  /// No description provided for @notesUnlinkedToast.
  ///
  /// In en, this message translates to:
  /// **'Link removed: {title}'**
  String notesUnlinkedToast(String title);

  /// No description provided for @notesRestoredToast.
  ///
  /// In en, this message translates to:
  /// **'Restored: {title}'**
  String notesRestoredToast(String title);

  /// No description provided for @notesQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick note'**
  String get notesQuick;

  /// No description provided for @notesQuickSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: {title}'**
  String notesQuickSaved(String title);

  /// No description provided for @notesLastEdited.
  ///
  /// In en, this message translates to:
  /// **'Last note, {when}'**
  String notesLastEdited(String when);

  /// No description provided for @planningToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get planningToday;

  /// No description provided for @planningTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get planningTomorrow;

  /// No description provided for @planningYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get planningYesterday;

  /// The day inside a sentence, such as “Due today”.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get planningTodayIn;

  /// The day inside a sentence.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get planningTomorrowIn;

  /// The day inside a sentence.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get planningYesterdayIn;

  /// A quick choice: the first day of next week, a Sunday.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get planningNextWeek;

  /// No description provided for @planningNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get planningNoDate;

  /// A day and the time on it, such as "Tomorrow, 5:00 PM".
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String planningDayAndTime(String day, String time);

  /// No description provided for @planningTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get planningTime;

  /// No description provided for @planningAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get planningAddTime;

  /// No description provided for @planningRemoveTime.
  ///
  /// In en, this message translates to:
  /// **'Remove the time'**
  String get planningRemoveTime;

  /// Shown when a time before the start of the logical day is chosen.
  ///
  /// In en, this message translates to:
  /// **'This is the night of {day}, in the early hours of {next}.'**
  String planningNightNote(String day, String next);

  /// No description provided for @planningEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every day} other{Every {count} days}}'**
  String planningEveryDays(int count);

  /// No description provided for @planningEveryWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every week} other{Every {count} weeks}}'**
  String planningEveryWeeks(int count);

  /// No description provided for @planningEveryMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every month} other{Every {count} months}}'**
  String planningEveryMonths(int count);

  /// No description provided for @planningEveryYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every year} other{Every {count} years}}'**
  String planningEveryYears(int count);

  /// A weekly rule with its weekdays, such as "Every week on Sunday and Tuesday".
  ///
  /// In en, this message translates to:
  /// **'{rule} on {days}'**
  String planningOnDays(String rule, String days);

  /// No description provided for @planningUntil.
  ///
  /// In en, this message translates to:
  /// **'{rule}, until {day}'**
  String planningUntil(String rule, String day);

  /// No description provided for @planningTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{rule}, only once} other{{rule}, {count} times in all}}'**
  String planningTimes(int count, String rule);

  /// No description provided for @planningRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get planningRepeat;

  /// No description provided for @planningRepeatNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get planningRepeatNever;

  /// No description provided for @planningUnitNone.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get planningUnitNone;

  /// No description provided for @planningUnitDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get planningUnitDay;

  /// No description provided for @planningUnitWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get planningUnitWeek;

  /// No description provided for @planningUnitMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get planningUnitMonth;

  /// No description provided for @planningUnitYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get planningUnitYear;

  /// No description provided for @planningInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get planningInterval;

  /// No description provided for @planningIntervalMore.
  ///
  /// In en, this message translates to:
  /// **'Longer interval'**
  String get planningIntervalMore;

  /// No description provided for @planningIntervalLess.
  ///
  /// In en, this message translates to:
  /// **'Shorter interval'**
  String get planningIntervalLess;

  /// No description provided for @planningEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get planningEnds;

  /// No description provided for @planningEndsNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get planningEndsNever;

  /// No description provided for @planningEndsOn.
  ///
  /// In en, this message translates to:
  /// **'On a date'**
  String get planningEndsOn;

  /// No description provided for @planningEndsAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get planningEndsAfter;

  /// No description provided for @planningCount.
  ///
  /// In en, this message translates to:
  /// **'Number of times'**
  String get planningCount;

  /// No description provided for @planningCountMore.
  ///
  /// In en, this message translates to:
  /// **'More times'**
  String get planningCountMore;

  /// No description provided for @planningCountLess.
  ///
  /// In en, this message translates to:
  /// **'Fewer times'**
  String get planningCountLess;

  /// Title of the question how far a change of something repeating goes.
  ///
  /// In en, this message translates to:
  /// **'Which ones?'**
  String get planningScopeTitle;

  /// No description provided for @planningScopeOne.
  ///
  /// In en, this message translates to:
  /// **'Only this one'**
  String get planningScopeOne;

  /// No description provided for @planningScopeFollowing.
  ///
  /// In en, this message translates to:
  /// **'This and the following'**
  String get planningScopeFollowing;

  /// No description provided for @planningScopeAll.
  ///
  /// In en, this message translates to:
  /// **'All of them'**
  String get planningScopeAll;

  /// No description provided for @quickAddField.
  ///
  /// In en, this message translates to:
  /// **'Write a task or an appointment'**
  String get quickAddField;

  /// An example of what can be written in the field.
  ///
  /// In en, this message translates to:
  /// **'Physics review tomorrow 5 pm #uni'**
  String get quickAddHint;

  /// No description provided for @quickAddTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get quickAddTask;

  /// No description provided for @quickAddAppointment.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get quickAddAppointment;

  /// No description provided for @quickAddNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get quickAddNote;

  /// No description provided for @quickAddDrawing.
  ///
  /// In en, this message translates to:
  /// **'New drawing'**
  String get quickAddDrawing;

  /// No description provided for @quickAddKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get quickAddKindTask;

  /// No description provided for @quickAddKindAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get quickAddKindAppointment;

  /// Stands for the title while only a day or a time was typed.
  ///
  /// In en, this message translates to:
  /// **'Write what it is about'**
  String get quickAddNoTitle;

  /// No description provided for @quickAddPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned: {when}'**
  String quickAddPlanned(String when);

  /// No description provided for @quickAddUnplanned.
  ///
  /// In en, this message translates to:
  /// **'No day yet. It goes to the tasks not planned.'**
  String get quickAddUnplanned;

  /// No description provided for @quickAddNeedsDay.
  ///
  /// In en, this message translates to:
  /// **'Add a day or a time, such as “Thursday 10 am”.'**
  String get quickAddNeedsDay;

  /// No description provided for @quickAddWhichHalf.
  ///
  /// In en, this message translates to:
  /// **'Morning or evening?'**
  String get quickAddWhichHalf;

  /// No description provided for @quickAddWhichHalfDeadline.
  ///
  /// In en, this message translates to:
  /// **'Due in the morning or evening?'**
  String get quickAddWhichHalfDeadline;

  /// No description provided for @quickAddUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {day}'**
  String quickAddUntil(String day);

  /// No description provided for @quickAddPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low priority'**
  String get quickAddPriorityLow;

  /// No description provided for @quickAddPriorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium priority'**
  String get quickAddPriorityMedium;

  /// No description provided for @quickAddPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High priority'**
  String get quickAddPriorityHigh;

  /// No description provided for @quickAddDismissHint.
  ///
  /// In en, this message translates to:
  /// **'Tap one to keep its words in the title.'**
  String get quickAddDismissHint;

  /// No description provided for @quickAddDismiss.
  ///
  /// In en, this message translates to:
  /// **'{meaning}. Keep “{words}” in the title'**
  String quickAddDismiss(String meaning, String words);

  /// No description provided for @quickAddDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get quickAddDetails;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get remindersTitle;

  /// No description provided for @remindersNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get remindersNone;

  /// No description provided for @remindersAtTheTime.
  ///
  /// In en, this message translates to:
  /// **'At the time'**
  String get remindersAtTheTime;

  /// No description provided for @remindersMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute before} other{{count} minutes before}}'**
  String remindersMinutesBefore(int count);

  /// No description provided for @remindersHoursBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour before} other{{count} hours before}}'**
  String remindersHoursBefore(int count);

  /// No description provided for @remindersDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day before} other{{count} days before}}'**
  String remindersDaysBefore(int count);

  /// A length that is not whole hours, such as "1 h 30 min before".
  ///
  /// In en, this message translates to:
  /// **'{duration} before'**
  String remindersBefore(String duration);

  /// The reminder of something that takes a whole day.
  ///
  /// In en, this message translates to:
  /// **'On the day at {time}'**
  String remindersOnTheDay(String time);

  /// No description provided for @remindersDaysBeforeAt.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The day before at {time}} other{{count} days before at {time}}}'**
  String remindersDaysBeforeAt(int count, String time);

  /// Below the chosen reminders, when the device will not show them.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off in the device’s settings.'**
  String get remindersOff;

  /// The second line of a notification about a task.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {when}'**
  String remindersDeadline(String when);

  /// The kind of notification, in the settings of the device.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersChannel;

  /// No description provided for @remindersChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'The tasks and appointments you asked to be reminded of.'**
  String get remindersChannelDescription;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get reportsWeekly;

  /// No description provided for @reportsMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get reportsMonthly;

  /// No description provided for @reportsWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'The week'**
  String get reportsWeekTitle;

  /// No description provided for @reportsMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'The month'**
  String get reportsMonthTitle;

  /// No description provided for @reportsFirstComes.
  ///
  /// In en, this message translates to:
  /// **'The first report is written when a week with entries has ended.'**
  String get reportsFirstComes;

  /// No description provided for @reportsNoWeeks.
  ///
  /// In en, this message translates to:
  /// **'A report is written for each week that has ended and has entries in it.'**
  String get reportsNoWeeks;

  /// No description provided for @reportsNoMonths.
  ///
  /// In en, this message translates to:
  /// **'A report is written for each month that has ended and has entries in it.'**
  String get reportsNoMonths;

  /// No description provided for @reportsNothing.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to report for these days.'**
  String get reportsNothing;

  /// No description provided for @reportsNoneFor.
  ///
  /// In en, this message translates to:
  /// **'No report for {dates}.'**
  String reportsNoneFor(String dates);

  /// No description provided for @reportsFind.
  ///
  /// In en, this message translates to:
  /// **'Go to a date'**
  String get reportsFind;

  /// No description provided for @reportsFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find the report of a day'**
  String get reportsFindTitle;

  /// No description provided for @reportsHasReflection.
  ///
  /// In en, this message translates to:
  /// **'with your reflection'**
  String get reportsHasReflection;

  /// No description provided for @reportsTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a sentence to see the records behind it.'**
  String get reportsTapHint;

  /// No description provided for @reportsBehind.
  ///
  /// In en, this message translates to:
  /// **'Behind this sentence'**
  String get reportsBehind;

  /// No description provided for @reportsActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Days with entries'**
  String get reportsActiveDays;

  /// No description provided for @reportsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get reportsCopy;

  /// No description provided for @reportsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get reportsCopied;

  /// No description provided for @reportsSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get reportsSaveImage;

  /// No description provided for @reportsImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get reportsImageSaved;

  /// No description provided for @reportsReflection.
  ///
  /// In en, this message translates to:
  /// **'Your reflection'**
  String get reportsReflection;

  /// No description provided for @reportsNoReflection.
  ///
  /// In en, this message translates to:
  /// **'Nothing written about this week yet.'**
  String get reportsNoReflection;

  /// No description provided for @reportsWrite.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get reportsWrite;

  /// No description provided for @reportsReflectionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reflection deleted'**
  String get reportsReflectionDeleted;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly review'**
  String get reviewTitle;

  /// No description provided for @reviewStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {part} of {whole}'**
  String reviewStepOf(int part, int whole);

  /// No description provided for @reviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get reviewNext;

  /// No description provided for @reviewFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get reviewFinish;

  /// No description provided for @reviewReport.
  ///
  /// In en, this message translates to:
  /// **'How it went'**
  String get reviewReport;

  /// No description provided for @reviewWins.
  ///
  /// In en, this message translates to:
  /// **'What went well'**
  String get reviewWins;

  /// No description provided for @reviewWinsNote.
  ///
  /// In en, this message translates to:
  /// **'Read from your records of the week.'**
  String get reviewWinsNote;

  /// No description provided for @reviewNoWins.
  ///
  /// In en, this message translates to:
  /// **'Nothing stands out in the records this time. What went well outside them can go into your reflection.'**
  String get reviewNoWins;

  /// No description provided for @reviewTasks.
  ///
  /// In en, this message translates to:
  /// **'What is left over'**
  String get reviewTasks;

  /// No description provided for @reviewTasksNote.
  ///
  /// In en, this message translates to:
  /// **'Planned tasks whose day has passed. Each one needs a decision.'**
  String get reviewTasksNote;

  /// No description provided for @reviewNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No task is waiting for a decision.'**
  String get reviewNoTasks;

  /// No description provided for @reviewDecide.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Decide on this task} other{Decide on these {count} tasks}}'**
  String reviewDecide(int count);

  /// No description provided for @reviewGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get reviewGoals;

  /// No description provided for @reviewGoalsNote.
  ///
  /// In en, this message translates to:
  /// **'A change applies from tomorrow. Past days keep the goal they had.'**
  String get reviewGoalsNote;

  /// No description provided for @reviewNoGoals.
  ///
  /// In en, this message translates to:
  /// **'No tracker has a goal that can be adjusted here.'**
  String get reviewNoGoals;

  /// No description provided for @reviewFromTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{goal}, from tomorrow'**
  String reviewFromTomorrow(String goal);

  /// No description provided for @reviewGoalChanged.
  ///
  /// In en, this message translates to:
  /// **'New goal for {name}, from tomorrow'**
  String reviewGoalChanged(String name);

  /// No description provided for @reviewFrom.
  ///
  /// In en, this message translates to:
  /// **'{name}: from'**
  String reviewFrom(String name);

  /// No description provided for @reviewTo.
  ///
  /// In en, this message translates to:
  /// **'{name}: to'**
  String reviewTo(String name);

  /// No description provided for @reviewReflection.
  ///
  /// In en, this message translates to:
  /// **'In your words'**
  String get reviewReflection;

  /// No description provided for @reviewReflectionNote.
  ///
  /// In en, this message translates to:
  /// **'Kept with the report of this week.'**
  String get reviewReflectionNote;

  /// No description provided for @reviewReflectionHint.
  ///
  /// In en, this message translates to:
  /// **'Write as much or as little as you like'**
  String get reviewReflectionHint;

  /// No description provided for @reviewPromptA.
  ///
  /// In en, this message translates to:
  /// **'What do you want to remember from this week?'**
  String get reviewPromptA;

  /// No description provided for @reviewPromptB.
  ///
  /// In en, this message translates to:
  /// **'What got in the way, and what helped?'**
  String get reviewPromptB;

  /// No description provided for @reviewPromptC.
  ///
  /// In en, this message translates to:
  /// **'What would you do differently if the week started again?'**
  String get reviewPromptC;

  /// No description provided for @reviewSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as you write.'**
  String get reviewSaved;

  /// No description provided for @reviewPlan.
  ///
  /// In en, this message translates to:
  /// **'The week ahead'**
  String get reviewPlan;

  /// No description provided for @reviewPlanNote.
  ///
  /// In en, this message translates to:
  /// **'Add a task to a day, or leave the days as they are.'**
  String get reviewPlanNote;

  /// No description provided for @reviewNoDayYet.
  ///
  /// In en, this message translates to:
  /// **'Without a day yet'**
  String get reviewNoDayYet;

  /// No description provided for @reviewPickDay.
  ///
  /// In en, this message translates to:
  /// **'Pick a day'**
  String get reviewPickDay;

  /// No description provided for @reviewAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task on {day}'**
  String reviewAddTask(String day);

  /// No description provided for @reviewOffer.
  ///
  /// In en, this message translates to:
  /// **'Weekly review, {dates}'**
  String reviewOffer(String dates);

  /// No description provided for @reviewStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get reviewStart;

  /// No description provided for @reviewDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss the review'**
  String get reviewDismiss;

  /// No description provided for @reviewDismissed.
  ///
  /// In en, this message translates to:
  /// **'Review dismissed'**
  String get reviewDismissed;

  /// No description provided for @screenTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen time'**
  String get screenTimeTitle;

  /// No description provided for @screenTimeSwitch.
  ///
  /// In en, this message translates to:
  /// **'Show screen time'**
  String get screenTimeSwitch;

  /// No description provided for @screenTimeExplanation.
  ///
  /// In en, this message translates to:
  /// **'Disciline reads from Android how long each app was on screen, to show it to you. App names are never saved, exported or sent. Only the total of each day is kept, on this device, unless you set a tracker to fill from it. Turn it on, then allow usage access for Disciline.'**
  String get screenTimeExplanation;

  /// No description provided for @screenTimeLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get screenTimeLimit;

  /// No description provided for @screenTimeLimitHint.
  ///
  /// In en, this message translates to:
  /// **'Going over it lowers that day’s adherence, like an upper-limit goal. A change does not affect past days.'**
  String get screenTimeLimitHint;

  /// No description provided for @screenTimeLimitLess.
  ///
  /// In en, this message translates to:
  /// **'Shorten the limit'**
  String get screenTimeLimitLess;

  /// No description provided for @screenTimeLimitMore.
  ///
  /// In en, this message translates to:
  /// **'Lengthen the limit'**
  String get screenTimeLimitMore;

  /// No description provided for @screenTimeNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Usage access is not allowed yet.'**
  String get screenTimeNeedsPermission;

  /// No description provided for @screenTimeFailed.
  ///
  /// In en, this message translates to:
  /// **'Screen time could not be read.'**
  String get screenTimeFailed;

  /// No description provided for @screenTimeAllow.
  ///
  /// In en, this message translates to:
  /// **'Open usage access'**
  String get screenTimeAllow;

  /// No description provided for @screenTimeRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get screenTimeRetry;

  /// No description provided for @screenTimeRestricted.
  ///
  /// In en, this message translates to:
  /// **'If Android says the setting is restricted: open App info, tap the menu (⋮), choose “Allow restricted settings”, then try again.'**
  String get screenTimeRestricted;

  /// No description provided for @screenTimeAppInfo.
  ///
  /// In en, this message translates to:
  /// **'App info'**
  String get screenTimeAppInfo;

  /// No description provided for @screenTimeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get screenTimeToday;

  /// No description provided for @screenTimeWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get screenTimeWeek;

  /// No description provided for @screenTimeMostUsed.
  ///
  /// In en, this message translates to:
  /// **'Most used today'**
  String get screenTimeMostUsed;

  /// No description provided for @screenTimeOtherApps.
  ///
  /// In en, this message translates to:
  /// **'Other apps'**
  String get screenTimeOtherApps;

  /// No description provided for @screenTimeNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get screenTimeNoData;

  /// No description provided for @screenTimeNoApps.
  ///
  /// In en, this message translates to:
  /// **'No app use recorded today.'**
  String get screenTimeNoApps;

  /// No description provided for @screenTimeChart.
  ///
  /// In en, this message translates to:
  /// **'Screen time over the last 7 days'**
  String get screenTimeChart;

  /// No description provided for @screenTimeDayNote.
  ///
  /// In en, this message translates to:
  /// **'A day starts at the hour set in Settings. Android keeps usage history for a few days only.'**
  String get screenTimeDayNote;

  /// No description provided for @screenTimeWithin.
  ///
  /// In en, this message translates to:
  /// **'Within the {limit} limit'**
  String screenTimeWithin(String limit);

  /// No description provided for @screenTimeOver.
  ///
  /// In en, this message translates to:
  /// **'Over the {limit} limit by {over}'**
  String screenTimeOver(String over, String limit);

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get backupTasks;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Task lists'**
  String get backupTaskLists;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Time spent on tasks'**
  String get backupTaskSessions;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get backupAppointments;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Changed dates of repeating appointments'**
  String get backupAppointmentChanges;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get backupNotes;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Note folders'**
  String get backupNoteFolders;

  /// Says what a row of the recently deleted list was.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get settingsDeletedTask;

  /// Says what a row of the recently deleted list was.
  ///
  /// In en, this message translates to:
  /// **'Task list'**
  String get settingsDeletedTaskList;

  /// Says what a row of the recently deleted list was.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get settingsDeletedAppointment;

  /// Says what a row of the recently deleted list was.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get settingsDeletedNote;

  /// Says what a row of the recently deleted list was.
  ///
  /// In en, this message translates to:
  /// **'Note folder'**
  String get settingsDeletedNoteFolder;

  /// Stands for the name of a deleted note without words.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get settingsDeletedUntitled;

  /// A kind of record in the import summary.
  ///
  /// In en, this message translates to:
  /// **'Week reviews'**
  String get backupWeekReviews;

  /// Says what a row of the recently deleted list was.
  ///
  /// In en, this message translates to:
  /// **'Week review'**
  String get settingsDeletedWeekReview;

  /// No description provided for @settingsSectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsSectionGeneral;

  /// No description provided for @settingsSectionFeel.
  ///
  /// In en, this message translates to:
  /// **'Look and feel'**
  String get settingsSectionFeel;

  /// No description provided for @settingsSectionData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settingsSectionData;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsFollowDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get settingsFollowDevice;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get settingsLanguageArabic;

  /// No description provided for @settingsDayStart.
  ///
  /// In en, this message translates to:
  /// **'Day starts at'**
  String get settingsDayStart;

  /// No description provided for @settingsDayStartHint.
  ///
  /// In en, this message translates to:
  /// **'Late nights count for the day before'**
  String get settingsDayStartHint;

  /// No description provided for @settingsDayStartExample.
  ///
  /// In en, this message translates to:
  /// **'An entry logged at {time} counts for the day before.'**
  String settingsDayStartExample(String time);

  /// No description provided for @settingsDayStartKept.
  ///
  /// In en, this message translates to:
  /// **'Entries you have already logged keep their day.'**
  String get settingsDayStartKept;

  /// No description provided for @settingsDayStartWheel.
  ///
  /// In en, this message translates to:
  /// **'Hour at which the day starts'**
  String get settingsDayStartWheel;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsHaptics;

  /// No description provided for @settingsHapticsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsHapticsOff;

  /// No description provided for @settingsHapticsLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsHapticsLight;

  /// No description provided for @settingsHapticsFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get settingsHapticsFull;

  /// No description provided for @settingsHapticsLightHint.
  ///
  /// In en, this message translates to:
  /// **'Light keeps the moments that matter: saving, timers and errors.'**
  String get settingsHapticsLightHint;

  /// No description provided for @settingsHapticsRich.
  ///
  /// In en, this message translates to:
  /// **'This device has a precise motor, so each action has its own feel.'**
  String get settingsHapticsRich;

  /// No description provided for @settingsHapticsClear.
  ///
  /// In en, this message translates to:
  /// **'This device plays the standard Android touch effects.'**
  String get settingsHapticsClear;

  /// No description provided for @settingsHapticsReduced.
  ///
  /// In en, this message translates to:
  /// **'This device has a simple motor, so only saving, errors and long presses are felt.'**
  String get settingsHapticsReduced;

  /// No description provided for @settingsHapticsSystem.
  ///
  /// In en, this message translates to:
  /// **'This device plays the standard iOS touch effects.'**
  String get settingsHapticsSystem;

  /// No description provided for @settingsHapticsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Touch feedback is off in your device settings, so nothing plays.'**
  String get settingsHapticsBlocked;

  /// No description provided for @settingsHapticsNone.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get settingsHapticsNone;

  /// No description provided for @settingsGlass.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get settingsGlass;

  /// No description provided for @settingsGlassRefractive.
  ///
  /// In en, this message translates to:
  /// **'Refractive'**
  String get settingsGlassRefractive;

  /// No description provided for @settingsGlassFrosted.
  ///
  /// In en, this message translates to:
  /// **'Frosted'**
  String get settingsGlassFrosted;

  /// No description provided for @settingsGlassSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get settingsGlassSolid;

  /// No description provided for @settingsGlassAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsGlassAutomatic;

  /// No description provided for @settingsGlassAutomaticHint.
  ///
  /// In en, this message translates to:
  /// **'The best look this device can keep up with'**
  String get settingsGlassAutomaticHint;

  /// No description provided for @settingsGlassRefractiveHint.
  ///
  /// In en, this message translates to:
  /// **'Bends what is behind it and uses the most battery'**
  String get settingsGlassRefractiveHint;

  /// No description provided for @settingsGlassFrostedHint.
  ///
  /// In en, this message translates to:
  /// **'Blurs what is behind it'**
  String get settingsGlassFrostedHint;

  /// No description provided for @settingsGlassSolidHint.
  ///
  /// In en, this message translates to:
  /// **'A plain dark surface that uses the least battery'**
  String get settingsGlassSolidHint;

  /// No description provided for @settingsGlassNow.
  ///
  /// In en, this message translates to:
  /// **'Showing now'**
  String get settingsGlassNow;

  /// No description provided for @settingsGlassSlow.
  ///
  /// In en, this message translates to:
  /// **'The app went down a level because this device was drawing the glass too slowly.'**
  String get settingsGlassSlow;

  /// No description provided for @settingsGlassUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device cannot draw refractive glass.'**
  String get settingsGlassUnsupported;

  /// No description provided for @settingsGlassContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast is on in your device settings, so the glass is solid.'**
  String get settingsGlassContrast;

  /// No description provided for @settingsGlassReturn.
  ///
  /// In en, this message translates to:
  /// **'Return to refractive'**
  String get settingsGlassReturn;

  /// No description provided for @settingsBarIndicator.
  ///
  /// In en, this message translates to:
  /// **'Bottom bar indicator'**
  String get settingsBarIndicator;

  /// No description provided for @settingsBarIndicatorBubble.
  ///
  /// In en, this message translates to:
  /// **'Bubble'**
  String get settingsBarIndicatorBubble;

  /// No description provided for @settingsBarIndicatorPill.
  ///
  /// In en, this message translates to:
  /// **'Pill'**
  String get settingsBarIndicatorPill;

  /// No description provided for @settingsBarIndicatorBubbleHint.
  ///
  /// In en, this message translates to:
  /// **'A drop of liquid glass that slides over the tabs. Hold it to drag it.'**
  String get settingsBarIndicatorBubbleHint;

  /// No description provided for @settingsBarIndicatorPillHint.
  ///
  /// In en, this message translates to:
  /// **'A lit pill behind the open tab'**
  String get settingsBarIndicatorPillHint;

  /// No description provided for @settingsBarIndicatorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'With solid glass or reduced motion, the pill is shown instead of the bubble.'**
  String get settingsBarIndicatorUnavailable;

  /// No description provided for @settingsMotion.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get settingsMotion;

  /// No description provided for @settingsMotionReduced.
  ///
  /// In en, this message translates to:
  /// **'Reduced'**
  String get settingsMotionReduced;

  /// No description provided for @settingsMotionSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Follows the motion setting of your device.'**
  String get settingsMotionSystemHint;

  /// No description provided for @settingsMotionSystemReducedHint.
  ///
  /// In en, this message translates to:
  /// **'Your device asks for less motion, and the app follows it.'**
  String get settingsMotionSystemReducedHint;

  /// No description provided for @settingsMotionReducedHint.
  ///
  /// In en, this message translates to:
  /// **'Short fades replace movement.'**
  String get settingsMotionReducedHint;

  /// No description provided for @settingsExportJson.
  ///
  /// In en, this message translates to:
  /// **'Full backup'**
  String get settingsExportJson;

  /// No description provided for @settingsExportJsonHint.
  ///
  /// In en, this message translates to:
  /// **'A JSON file that can be imported again'**
  String get settingsExportJsonHint;

  /// No description provided for @settingsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export entries'**
  String get settingsExportCsv;

  /// No description provided for @settingsExportCsvHint.
  ///
  /// In en, this message translates to:
  /// **'A CSV file for spreadsheets'**
  String get settingsExportCsvHint;

  /// No description provided for @settingsImport.
  ///
  /// In en, this message translates to:
  /// **'Import a backup'**
  String get settingsImport;

  /// No description provided for @settingsImportHint.
  ///
  /// In en, this message translates to:
  /// **'You see what changes before anything is merged'**
  String get settingsImportHint;

  /// No description provided for @settingsWorking.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get settingsWorking;

  /// No description provided for @settingsExportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: {name}'**
  String settingsExportSaved(String name);

  /// No description provided for @settingsExportDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Download started: {name}'**
  String settingsExportDownloaded(String name);

  /// No description provided for @settingsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved. Try again.'**
  String get settingsExportFailed;

  /// No description provided for @settingsExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no entries to export yet.'**
  String get settingsExportEmpty;

  /// No description provided for @settingsImportDone.
  ///
  /// In en, this message translates to:
  /// **'The backup has been merged.'**
  String get settingsImportDone;

  /// No description provided for @settingsImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened. Try again.'**
  String get settingsImportUnreadable;

  /// No description provided for @settingsImportNotExport.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Disciline backup.'**
  String get settingsImportNotExport;

  /// No description provided for @settingsImportNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer version. Update the app, then try again.'**
  String get settingsImportNewer;

  /// No description provided for @settingsImportDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged. Nothing has been changed.'**
  String get settingsImportDamaged;

  /// No description provided for @settingsImportFailed.
  ///
  /// In en, this message translates to:
  /// **'The merge did not finish. Import the file again to complete it.'**
  String get settingsImportFailed;

  /// No description provided for @settingsImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge this backup?'**
  String get settingsImportTitle;

  /// No description provided for @settingsImportDate.
  ///
  /// In en, this message translates to:
  /// **'Exported on {date}'**
  String settingsImportDate(String date);

  /// No description provided for @settingsImportTrackers.
  ///
  /// In en, this message translates to:
  /// **'Trackers'**
  String get settingsImportTrackers;

  /// No description provided for @settingsImportCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsImportCategories;

  /// No description provided for @settingsImportEntries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get settingsImportEntries;

  /// No description provided for @settingsImportNew.
  ///
  /// In en, this message translates to:
  /// **'New: {count}'**
  String settingsImportNew(int count);

  /// No description provided for @settingsImportUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated: {count}'**
  String settingsImportUpdated(int count);

  /// No description provided for @settingsImportDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted here: {count}'**
  String settingsImportDeleted(int count);

  /// No description provided for @settingsImportDeletedHint.
  ///
  /// In en, this message translates to:
  /// **'What is deleted here moves to Recently deleted.'**
  String get settingsImportDeletedHint;

  /// No description provided for @settingsImportArchive.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get settingsImportArchive;

  /// No description provided for @settingsImportArchiveCount.
  ///
  /// In en, this message translates to:
  /// **'Added to the list: {count}'**
  String settingsImportArchiveCount(int count);

  /// No description provided for @settingsImportTimer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 running timer} other{{count} running timers}}'**
  String settingsImportTimer(int count);

  /// No description provided for @settingsImportTimerHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Continues on this device} other{Continue on this device}}'**
  String settingsImportTimerHint(int count);

  /// No description provided for @settingsImportKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 record is already up to date here and stays as it is.} other{{count} records are already up to date here and stay as they are.}}'**
  String settingsImportKept(int count);

  /// No description provided for @settingsImportOrphans.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 entry is left out because its tracker is missing.} other{{count} entries are left out because their tracker is missing.}}'**
  String settingsImportOrphans(int count);

  /// No description provided for @settingsImportNothing.
  ///
  /// In en, this message translates to:
  /// **'Everything in this backup is already on this device.'**
  String get settingsImportNothing;

  /// No description provided for @settingsImportSettings.
  ///
  /// In en, this message translates to:
  /// **'Use its settings too'**
  String get settingsImportSettings;

  /// No description provided for @settingsImportSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Language, day start, vibration, glass and motion'**
  String get settingsImportSettingsHint;

  /// No description provided for @settingsImportAction.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get settingsImportAction;

  /// No description provided for @settingsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get settingsDeleted;

  /// No description provided for @settingsDeletedHint.
  ///
  /// In en, this message translates to:
  /// **'Kept for 30 days'**
  String get settingsDeletedHint;

  /// No description provided for @settingsDeletedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been deleted in the last 30 days.'**
  String get settingsDeletedEmpty;

  /// No description provided for @settingsDeletedTracker.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get settingsDeletedTracker;

  /// No description provided for @settingsDeletedCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get settingsDeletedCategory;

  /// No description provided for @settingsDeletedDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Removed for good in 1 day} other{Removed for good in {count} days}}'**
  String settingsDeletedDaysLeft(int count);

  /// No description provided for @settingsDeletedHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 deleted entry will appear here once its tracker is restored.} other{{count} deleted entries will appear here once their tracker is restored.}}'**
  String settingsDeletedHidden(int count);

  /// No description provided for @settingsDeletedRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get settingsDeletedRestore;

  /// No description provided for @settingsDeletedRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored: {name}'**
  String settingsDeletedRestored(String name);

  /// No description provided for @settingsDeletedMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get settingsDeletedMore;

  /// No description provided for @settingsValueYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get settingsValueYes;

  /// No description provided for @settingsValueNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get settingsValueNo;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// What the settings button beside the title of the Library does, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get shellOpenSettings;

  /// Tab name.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get shellTabTimeline;

  /// Tab name: the place of trackers, tasks and notes.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get shellTabLibrary;

  /// The small live timer in the bars, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Open the timer: {name}'**
  String shellOpenTimer(String name);

  /// No description provided for @streakUnit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{day in a row} other{days in a row}}'**
  String streakUnit(int count);

  /// No description provided for @streakAnnounce.
  ///
  /// In en, this message translates to:
  /// **'{name}: {count} days in a row'**
  String streakAnnounce(String name, int count);

  /// No description provided for @tasksNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get tasksNew;

  /// No description provided for @tasksEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get tasksEdit;

  /// No description provided for @tasksDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get tasksDelete;

  /// No description provided for @tasksGone.
  ///
  /// In en, this message translates to:
  /// **'This task no longer exists.'**
  String get tasksGone;

  /// No description provided for @tasksSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be saved. Try again.'**
  String get tasksSaveFailed;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tasksTitle;

  /// No description provided for @tasksTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What is there to do?'**
  String get tasksTitleHint;

  /// No description provided for @tasksTitleMissing.
  ///
  /// In en, this message translates to:
  /// **'Write a title.'**
  String get tasksTitleMissing;

  /// No description provided for @tasksNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get tasksNote;

  /// No description provided for @tasksWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get tasksWhen;

  /// The day the user means to work on the task.
  ///
  /// In en, this message translates to:
  /// **'Work on it'**
  String get tasksWorkDate;

  /// No description provided for @tasksWorkDateHint.
  ///
  /// In en, this message translates to:
  /// **'Puts it in the plan of that day'**
  String get tasksWorkDateHint;

  /// No description provided for @tasksDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get tasksDeadline;

  /// No description provided for @tasksDeadlineHint.
  ///
  /// In en, this message translates to:
  /// **'When it must be done'**
  String get tasksDeadlineHint;

  /// No description provided for @tasksRepeatNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'A repeating task needs a day to begin on.'**
  String get tasksRepeatNeedsDate;

  /// No description provided for @tasksWorkPastDeadline.
  ///
  /// In en, this message translates to:
  /// **'The work is planned after the deadline.'**
  String get tasksWorkPastDeadline;

  /// No description provided for @tasksEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get tasksEstimate;

  /// No description provided for @tasksEstimateNone.
  ///
  /// In en, this message translates to:
  /// **'No estimate'**
  String get tasksEstimateNone;

  /// No description provided for @tasksEstimateIs.
  ///
  /// In en, this message translates to:
  /// **'Estimate {duration}'**
  String tasksEstimateIs(String duration);

  /// No description provided for @tasksTimeSpent.
  ///
  /// In en, this message translates to:
  /// **'Time spent'**
  String get tasksTimeSpent;

  /// No description provided for @tasksTimeNone.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get tasksTimeNone;

  /// No description provided for @tasksNoSessions.
  ///
  /// In en, this message translates to:
  /// **'No time has been spent on this task yet.'**
  String get tasksNoSessions;

  /// No description provided for @tasksSessionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {duration}'**
  String tasksSessionDeleted(String duration);

  /// No description provided for @tasksSpentBefore.
  ///
  /// In en, this message translates to:
  /// **'{duration} spent before'**
  String tasksSpentBefore(String duration);

  /// No description provided for @tasksSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get tasksSteps;

  /// No description provided for @tasksStepAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a step'**
  String get tasksStepAdd;

  /// No description provided for @tasksStepHint.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get tasksStepHint;

  /// No description provided for @tasksStepNumber.
  ///
  /// In en, this message translates to:
  /// **'Step {number}'**
  String tasksStepNumber(String number);

  /// No description provided for @tasksStepRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the step {title}'**
  String tasksStepRemove(String title);

  /// No description provided for @tasksStepRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed: {title}'**
  String tasksStepRemoved(String title);

  /// Steps done out of all, such as "1/3 steps".
  ///
  /// In en, this message translates to:
  /// **'{ratio} steps'**
  String tasksStepsDone(String ratio);

  /// No description provided for @tasksDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get tasksDetails;

  /// No description provided for @tasksPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get tasksPriority;

  /// No description provided for @tasksPriorityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get tasksPriorityNone;

  /// No description provided for @tasksPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get tasksPriorityLow;

  /// No description provided for @tasksPriorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get tasksPriorityMedium;

  /// No description provided for @tasksPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get tasksPriorityHigh;

  /// No description provided for @tasksTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tasksTags;

  /// No description provided for @tasksTagNew.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get tasksTagNew;

  /// No description provided for @tasksEditTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tasksEditTags;

  /// No description provided for @tasksTracker.
  ///
  /// In en, this message translates to:
  /// **'Log time to'**
  String get tasksTracker;

  /// No description provided for @tasksTrackerNone.
  ///
  /// In en, this message translates to:
  /// **'No tracker'**
  String get tasksTrackerNone;

  /// No description provided for @tasksTrackerNote.
  ///
  /// In en, this message translates to:
  /// **'Time spent on the task is logged to this tracker too.'**
  String get tasksTrackerNote;

  /// No description provided for @tasksList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get tasksList;

  /// No description provided for @tasksLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get tasksLists;

  /// No description provided for @tasksListAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasksListAll;

  /// No description provided for @tasksListNone.
  ///
  /// In en, this message translates to:
  /// **'No list'**
  String get tasksListNone;

  /// No description provided for @tasksListNew.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get tasksListNew;

  /// No description provided for @tasksListEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit list'**
  String get tasksListEdit;

  /// No description provided for @tasksListsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit lists'**
  String get tasksListsEdit;

  /// No description provided for @tasksListEditNamed.
  ///
  /// In en, this message translates to:
  /// **'Edit the list {name}'**
  String tasksListEditNamed(String name);

  /// No description provided for @tasksListName.
  ///
  /// In en, this message translates to:
  /// **'Name of the list'**
  String get tasksListName;

  /// No description provided for @tasksListNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Write a name.'**
  String get tasksListNameMissing;

  /// No description provided for @tasksListDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the list, keep its tasks'**
  String get tasksListDelete;

  /// No description provided for @tasksListDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Deleted the list {name}'**
  String tasksListDeletedToast(String name);

  /// No description provided for @tasksListsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Lists keep tasks that belong together, each in its own color.'**
  String get tasksListsEmpty;

  /// No description provided for @tasksListChoose.
  ///
  /// In en, this message translates to:
  /// **'Move to a list'**
  String get tasksListChoose;

  /// No description provided for @tasksListCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{{name}, no open tasks} =1{{name}, 1 open task} other{{name}, {count} open tasks}}'**
  String tasksListCount(int count, String name);

  /// No description provided for @tasksViewOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tasksViewOpen;

  /// No description provided for @tasksViewDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasksViewDone;

  /// No description provided for @tasksViewDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get tasksViewDeleted;

  /// No description provided for @tasksEmptyOpen.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do. Write down the next thing.'**
  String get tasksEmptyOpen;

  /// No description provided for @tasksEmptyFilter.
  ///
  /// In en, this message translates to:
  /// **'No task matches the filter.'**
  String get tasksEmptyFilter;

  /// No description provided for @tasksEmptyDone.
  ///
  /// In en, this message translates to:
  /// **'Finished tasks appear here.'**
  String get tasksEmptyDone;

  /// No description provided for @tasksEmptyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted in the last 30 days.'**
  String get tasksEmptyDeleted;

  /// No description provided for @tasksBucketLeftOver.
  ///
  /// In en, this message translates to:
  /// **'From earlier days'**
  String get tasksBucketLeftOver;

  /// No description provided for @tasksBucketSoon.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days'**
  String get tasksBucketSoon;

  /// No description provided for @tasksBucketLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get tasksBucketLater;

  /// No description provided for @tasksBucketUnplanned.
  ///
  /// In en, this message translates to:
  /// **'Not planned'**
  String get tasksBucketUnplanned;

  /// No description provided for @tasksFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get tasksFilter;

  /// No description provided for @tasksFilterOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Filter, 1 condition set} other{Filter, {count} conditions set}}'**
  String tasksFilterOn(int count);

  /// No description provided for @tasksFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the filter'**
  String get tasksFilterClear;

  /// No description provided for @tasksSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get tasksSearch;

  /// No description provided for @tasksSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String tasksSelected(int count);

  /// Begins choosing several tasks, with this one.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get tasksSelect;

  /// No description provided for @tasksSelectionClose.
  ///
  /// In en, this message translates to:
  /// **'Stop selecting'**
  String get tasksSelectionClose;

  /// No description provided for @tasksActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get tasksActions;

  /// No description provided for @tasksMore.
  ///
  /// In en, this message translates to:
  /// **'More for {title}'**
  String tasksMore(String title);

  /// No description provided for @tasksMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Done: {title}'**
  String tasksMarkDone(String title);

  /// No description provided for @tasksComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get tasksComplete;

  /// No description provided for @tasksReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get tasksReopen;

  /// No description provided for @tasksRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get tasksRate;

  /// No description provided for @tasksRateTitle.
  ///
  /// In en, this message translates to:
  /// **'How well did it go?'**
  String get tasksRateTitle;

  /// No description provided for @tasksQualityIs.
  ///
  /// In en, this message translates to:
  /// **'Quality {rating}'**
  String tasksQualityIs(String rating);

  /// No description provided for @tasksDoneAt.
  ///
  /// In en, this message translates to:
  /// **'Done at {time}'**
  String tasksDoneAt(String time);

  /// No description provided for @tasksPlanToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasksPlanToday;

  /// No description provided for @tasksPlanTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasksPlanTomorrow;

  /// No description provided for @tasksPlanOther.
  ///
  /// In en, this message translates to:
  /// **'Another day'**
  String get tasksPlanOther;

  /// No description provided for @tasksUnplan.
  ///
  /// In en, this message translates to:
  /// **'Remove from the plan'**
  String get tasksUnplan;

  /// No description provided for @tasksMoveToList.
  ///
  /// In en, this message translates to:
  /// **'Move to a list'**
  String get tasksMoveToList;

  /// No description provided for @tasksDeleteRepeating.
  ///
  /// In en, this message translates to:
  /// **'This task repeats. Delete which?'**
  String get tasksDeleteRepeating;

  /// No description provided for @tasksMoveRepeating.
  ///
  /// In en, this message translates to:
  /// **'This task repeats. Move which?'**
  String get tasksMoveRepeating;

  /// No description provided for @tasksStartTimer.
  ///
  /// In en, this message translates to:
  /// **'Start the timer for {title}'**
  String tasksStartTimer(String title);

  /// No description provided for @tasksTimerKept.
  ///
  /// In en, this message translates to:
  /// **'Logged {duration} on {title}'**
  String tasksTimerKept(String duration, String title);

  /// No description provided for @tasksTimerCompleteTask.
  ///
  /// In en, this message translates to:
  /// **'Complete the task'**
  String get tasksTimerCompleteTask;

  /// No description provided for @tasksPlannedFor.
  ///
  /// In en, this message translates to:
  /// **'Planned for {day}'**
  String tasksPlannedFor(String day);

  /// No description provided for @tasksDeadlineOn.
  ///
  /// In en, this message translates to:
  /// **'Due {day}'**
  String tasksDeadlineOn(String day);

  /// No description provided for @tasksDeadlinePassed.
  ///
  /// In en, this message translates to:
  /// **'Was due {day}'**
  String tasksDeadlinePassed(String day);

  /// No description provided for @tasksPostponed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Postponed once} =2{Postponed twice} other{Postponed {count} times}}'**
  String tasksPostponed(int count);

  /// No description provided for @tasksCompletedNext.
  ///
  /// In en, this message translates to:
  /// **'Done: {title}. Next: {day}'**
  String tasksCompletedNext(String title, String day);

  /// No description provided for @tasksCompletedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Done: {title}} other{{count} tasks done}}'**
  String tasksCompletedToast(int count, String title);

  /// No description provided for @tasksReopenedToast.
  ///
  /// In en, this message translates to:
  /// **'Reopened: {title}'**
  String tasksReopenedToast(String title);

  /// No description provided for @tasksRatedToast.
  ///
  /// In en, this message translates to:
  /// **'{title}: {rating}'**
  String tasksRatedToast(String title, String rating);

  /// No description provided for @tasksRatingCleared.
  ///
  /// In en, this message translates to:
  /// **'Rating removed: {title}'**
  String tasksRatingCleared(String title);

  /// No description provided for @tasksPlannedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{title}: {day}} other{{count} tasks moved to {day}}}'**
  String tasksPlannedToast(int count, String title, String day);

  /// No description provided for @tasksPlannedPastDeadline.
  ///
  /// In en, this message translates to:
  /// **'{title}: {day}, after its deadline'**
  String tasksPlannedPastDeadline(String title, String day);

  /// No description provided for @tasksUnplannedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Out of the plan: {title}} other{{count} tasks taken out of the plan}}'**
  String tasksUnplannedToast(int count, String title);

  /// No description provided for @tasksMovedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{title} is in {list}} other{{count} tasks moved to {list}}}'**
  String tasksMovedToast(int count, String title, String list);

  /// No description provided for @tasksMovedOutToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{title} is in no list} other{{count} tasks taken out of their lists}}'**
  String tasksMovedOutToast(int count, String title);

  /// No description provided for @tasksTaggedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Tags changed: {title}} other{Tags changed on {count} tasks}}'**
  String tasksTaggedToast(int count, String title);

  /// No description provided for @tasksDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted: {title}} other{{count} tasks deleted}}'**
  String tasksDeletedToast(int count, String title);

  /// No description provided for @tasksRestoredToast.
  ///
  /// In en, this message translates to:
  /// **'Restored: {title}'**
  String tasksRestoredToast(String title);

  /// No description provided for @tasksAddedToast.
  ///
  /// In en, this message translates to:
  /// **'Added: {title}'**
  String tasksAddedToast(String title);

  /// The day the task is planned for, as inside a sentence: today, tomorrow, Sunday, Monday 28 December.
  ///
  /// In en, this message translates to:
  /// **'Added for {day}: {title}'**
  String tasksAddedOnToast(String day, String title);

  /// No description provided for @tasksSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Saved: {title}'**
  String tasksSavedToast(String title);

  /// No description provided for @tasksTriageTitle.
  ///
  /// In en, this message translates to:
  /// **'From earlier days'**
  String get tasksTriageTitle;

  /// No description provided for @tasksTriageNote.
  ///
  /// In en, this message translates to:
  /// **'These were not finished on their day. What should happen to them?'**
  String get tasksTriageNote;

  /// No description provided for @tasksTriageAllToday.
  ///
  /// In en, this message translates to:
  /// **'All to today'**
  String get tasksTriageAllToday;

  /// Opens a calendar to put a left-over task off to another day.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get tasksTriageOther;

  /// No description provided for @tasksTriageOpen.
  ///
  /// In en, this message translates to:
  /// **'Decide'**
  String get tasksTriageOpen;

  /// No description provided for @tasksTriagedToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task settled} other{{count} tasks settled}}'**
  String tasksTriagedToast(int count);

  /// No description provided for @timelineView.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timelineView;

  /// No description provided for @timelineDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get timelineDay;

  /// No description provided for @timelineWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get timelineWeek;

  /// No description provided for @timelineMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get timelineMonth;

  /// No description provided for @timelineYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get timelineYear;

  /// No description provided for @timelineGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to a date'**
  String get timelineGoTo;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Tap the line to add something at that moment.'**
  String get timelineEmpty;

  /// No description provided for @timelineAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get timelineAnyTime;

  /// No description provided for @timelineRunning.
  ///
  /// In en, this message translates to:
  /// **'The timer is running'**
  String get timelineRunning;

  /// No description provided for @timelinePaused.
  ///
  /// In en, this message translates to:
  /// **'The timer is paused'**
  String get timelinePaused;

  /// No description provided for @timelineSince.
  ///
  /// In en, this message translates to:
  /// **'Since {time}'**
  String timelineSince(String time);

  /// Several overdue tasks drawn as one.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 overdue} other{{count} overdue}}'**
  String timelineOverdue(int count);

  /// No description provided for @timelineDue.
  ///
  /// In en, this message translates to:
  /// **'Due: {title}'**
  String timelineDue(String title);

  /// No description provided for @timelineDueRow.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get timelineDueRow;

  /// No description provided for @timelineDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String timelineDaysLeft(int count);

  /// No description provided for @timelineDaysLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day late} other{{count} days late}}'**
  String timelineDaysLate(int count);

  /// No description provided for @timelineLeft.
  ///
  /// In en, this message translates to:
  /// **'{duration} left'**
  String timelineLeft(String duration);

  /// No description provided for @timelineLate.
  ///
  /// In en, this message translates to:
  /// **'{duration} late'**
  String timelineLate(String duration);

  /// One item, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {title}, {when}'**
  String timelineSummary(String kind, String title, String when);

  /// No description provided for @timelineKindLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get timelineKindLogged;

  /// No description provided for @timelineKindTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timelineKindTimer;

  /// No description provided for @timelineKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get timelineKindTask;

  /// No description provided for @timelineKindDone.
  ///
  /// In en, this message translates to:
  /// **'Finished task'**
  String get timelineKindDone;

  /// No description provided for @timelineKindOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue task'**
  String get timelineKindOverdue;

  /// No description provided for @timelineKindAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get timelineKindAppointment;

  /// No description provided for @timelineAddAt.
  ///
  /// In en, this message translates to:
  /// **'Add here'**
  String get timelineAddAt;

  /// No description provided for @timelineAddTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get timelineAddTask;

  /// No description provided for @timelineAddAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get timelineAddAppointment;

  /// No description provided for @timelineStartTimer.
  ///
  /// In en, this message translates to:
  /// **'Start timer'**
  String get timelineStartTimer;

  /// No description provided for @timelineOpenTimer.
  ///
  /// In en, this message translates to:
  /// **'Open timer'**
  String get timelineOpenTimer;

  /// No description provided for @timelineBringBack.
  ///
  /// In en, this message translates to:
  /// **'Bring back'**
  String get timelineBringBack;

  /// No description provided for @timelinePostpone.
  ///
  /// In en, this message translates to:
  /// **'Postpone'**
  String get timelinePostpone;

  /// No description provided for @timelineMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get timelineMore;

  /// No description provided for @timelineOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get timelineOpenTask;

  /// No description provided for @timelineGroup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items at this moment}}'**
  String timelineGroup(int count);

  /// No description provided for @timelineEstimateToast.
  ///
  /// In en, this message translates to:
  /// **'{title}: estimate {duration}'**
  String timelineEstimateToast(String title, String duration);

  /// No description provided for @timelineLoggedToast.
  ///
  /// In en, this message translates to:
  /// **'{title}: {hours}'**
  String timelineLoggedToast(String title, String hours);

  /// No description provided for @timelineChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'The change could not be saved.'**
  String get timelineChangeFailed;

  /// No description provided for @timerNoticeChannel.
  ///
  /// In en, this message translates to:
  /// **'Running timers'**
  String get timerNoticeChannel;

  /// No description provided for @timerNoticeChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'A silent notification for each running timer.'**
  String get timerNoticeChannelDescription;

  /// Button on the notification of a running timer: stop it and keep the time.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get timerNoticeFinish;

  /// No description provided for @planTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan for today'**
  String get planTitle;

  /// No description provided for @planProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {count} done'**
  String planProgress(String done, String count);

  /// No description provided for @planRate.
  ///
  /// In en, this message translates to:
  /// **'Rate {title}'**
  String planRate(String title);

  /// No description provided for @planLeftOver.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task from an earlier day} other{{count} tasks from earlier days}}'**
  String planLeftOver(int count);

  /// No description provided for @planLeftOverHint.
  ///
  /// In en, this message translates to:
  /// **'Today, later, or drop it?'**
  String get planLeftOverHint;

  /// Caption above the overall percentage of the day.
  ///
  /// In en, this message translates to:
  /// **'Today’s adherence'**
  String get todayAdherence;

  /// Difference from yesterday in percentage points; delta carries its sign, such as +6.
  ///
  /// In en, this message translates to:
  /// **'{delta} from yesterday'**
  String todayDelta(String delta);

  /// Shown when today’s percentage equals yesterday’s.
  ///
  /// In en, this message translates to:
  /// **'Same as yesterday'**
  String get todaySameAsYesterday;

  /// A day named above the percentage while the chart is being read.
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {month} {day}'**
  String todayDayLabel(String weekday, String day, String month);

  /// The small line chart, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Adherence over the last 7 days'**
  String get todayChart;

  /// Label under the bead on the day strip.
  ///
  /// In en, this message translates to:
  /// **'Now {time}'**
  String todayNow(String time);

  /// The day strip, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today’s timeline, with no sessions yet} one{Today’s timeline, with 1 session} other{Today’s timeline, with {count} sessions}}'**
  String todayStrip(int count);

  /// Shown before the first tracker exists.
  ///
  /// In en, this message translates to:
  /// **'Track what matters to you, with the fields you choose.'**
  String get todayEmptyMessage;

  /// Heading of Today before the first tracker exists.
  ///
  /// In en, this message translates to:
  /// **'Your day, on one line'**
  String get todayWelcomeTitle;

  /// Button under todayEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Create your first tracker'**
  String get todayCreateFirst;

  /// Shown when trackers exist but none is expected today.
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled for today.'**
  String get todayNothingScheduled;

  /// Button under todayNothingScheduled; opens the add sheet.
  ///
  /// In en, this message translates to:
  /// **'Log an entry'**
  String get todayLogEntry;

  /// Second line of a row whose goal is an upper limit.
  ///
  /// In en, this message translates to:
  /// **'Limit {value}'**
  String todayLimit(String value);

  /// Second line of a rating row whose goal is a minimum.
  ///
  /// In en, this message translates to:
  /// **'At least {value}'**
  String todayAtLeast(String value);

  /// Second line of a row whose goal is a range.
  ///
  /// In en, this message translates to:
  /// **'Between {from} and {to}'**
  String todayBetween(String from, String to);

  /// Second line of a time-of-day row whose goal is a latest time.
  ///
  /// In en, this message translates to:
  /// **'By {time}'**
  String todayUntil(String time);

  /// Second line of a time-of-day row whose goal is an earliest time.
  ///
  /// In en, this message translates to:
  /// **'From {time}'**
  String todayFrom(String time);

  /// Second line of a row that is due a number of times each week.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target} this week'**
  String todayWeekProgress(String done, String target);

  /// Second line of a row whose day was marked skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped today'**
  String get todaySkipped;

  /// Value of a row that has an entry but no figure to show.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get todayLogged;

  /// Second line of the row whose timer is running.
  ///
  /// In en, this message translates to:
  /// **'Timer running'**
  String get todayTimerRunning;

  /// State of a paused timer.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get todayTimerPaused;

  /// Button on the timer tile.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get todayPause;

  /// Button on the timer tile.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get todayResume;

  /// Button on the timer tile: stop and log the session.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get todayFinish;

  /// Quick action on a row, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Start the timer for {name}'**
  String todayStartTimer(String name);

  /// Quick action on a row, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Add one to {name}'**
  String todayAddOne(String name);

  /// Switch on a yes/no row, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} as done'**
  String todayMarkDone(String name);

  /// Undo toast after a quick +1.
  ///
  /// In en, this message translates to:
  /// **'Added one to {name}'**
  String todayOneAdded(String name);

  /// Which of the live timers is in front.
  ///
  /// In en, this message translates to:
  /// **'{place} of {count}'**
  String todayTimerPlace(int place, int count);

  /// today: todayReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get todayReorder;

  /// Editor title when creating.
  ///
  /// In en, this message translates to:
  /// **'New tracker'**
  String get editorTitleNew;

  /// Editor title when editing.
  ///
  /// In en, this message translates to:
  /// **'Edit tracker'**
  String get editorTitleEdit;

  /// Shown when the tracker to edit was deleted.
  ///
  /// In en, this message translates to:
  /// **'This tracker no longer exists.'**
  String get editorMissing;

  /// Shown when storage failed.
  ///
  /// In en, this message translates to:
  /// **'The tracker was not saved. Try again.'**
  String get editorSaveFailed;

  /// Toast after leaving the editor with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Changes discarded'**
  String get editorDiscarded;

  /// Heading above the optional examples.
  ///
  /// In en, this message translates to:
  /// **'Start from an example, or fill it in yourself'**
  String get editorTemplatesTitle;

  /// Caption above example trackers; choosing one opens the form filled in.
  ///
  /// In en, this message translates to:
  /// **'Or start from an example and make it yours'**
  String get editorExamples;

  /// Toast after an example overwrote edits.
  ///
  /// In en, this message translates to:
  /// **'Your entries were replaced by “{name}”'**
  String editorTemplateApplied(String name);

  /// Example tracker.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get editorTemplateSleep;

  /// Example tracker.
  ///
  /// In en, this message translates to:
  /// **'Study time'**
  String get editorTemplateStudy;

  /// Example tracker.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get editorTemplateWater;

  /// Example tracker.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get editorTemplateProtein;

  /// Example tracker.
  ///
  /// In en, this message translates to:
  /// **'Phone time'**
  String get editorTemplatePhone;

  /// Field of the Sleep example.
  ///
  /// In en, this message translates to:
  /// **'Asleep'**
  String get editorTemplateFieldAsleep;

  /// Rating field of the Sleep example.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get editorTemplateFieldQuality;

  /// Duration field of the examples.
  ///
  /// In en, this message translates to:
  /// **'Time spent'**
  String get editorTemplateFieldTime;

  /// Text field of the Study example.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get editorTemplateFieldTopic;

  /// Number field of the examples.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get editorTemplateFieldAmount;

  /// Unit of the Water example.
  ///
  /// In en, this message translates to:
  /// **'cups'**
  String get editorTemplateUnitCups;

  /// Unit of the Protein example.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get editorTemplateUnitGrams;

  /// Label and hint of the name field.
  ///
  /// In en, this message translates to:
  /// **'Tracker name'**
  String get editorNameLabel;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Give the tracker a name.'**
  String get editorNameMissing;

  /// Heading of the colour choice.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get editorColorLabel;

  /// Names of the palette colours, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{color, select, blue{Blue} green{Green} pink{Pink} cyan{Cyan} amber{Amber} violet{Violet} orange{Orange} lime{Lime} red{Red} orchid{Orchid} silver{Silver} other{Colour}}'**
  String editorColorName(String color);

  /// Opens the colour mixer.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get editorColorCustom;

  /// Slider.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get editorColorHue;

  /// Slider: saturation.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get editorColorStrength;

  /// Slider.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get editorColorBrightness;

  /// Title of the icon sheet.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get editorIconTitle;

  /// Button on the icon badge.
  ///
  /// In en, this message translates to:
  /// **'Change the icon'**
  String get editorIconChange;

  /// Tab of the icon sheet: drawn icons.
  ///
  /// In en, this message translates to:
  /// **'Icons'**
  String get editorIconTabIcons;

  /// Tab of the icon sheet: an emoji as the icon.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get editorIconTabEmoji;

  /// Tab of the icon sheet: one or two letters as the icon.
  ///
  /// In en, this message translates to:
  /// **'Letters'**
  String get editorIconTabLetters;

  /// Hint of the search field.
  ///
  /// In en, this message translates to:
  /// **'Search for an icon'**
  String get editorIconSearch;

  /// Chip that switches the icons from filled to outlined drawings.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get editorIconOutline;

  /// Shown when the search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No icon matches this search'**
  String get editorIconNoResults;

  /// Second line when the search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'Try another word, or use an emoji or letters.'**
  String get editorIconNoResultsHint;

  /// Heading over the icons that fit the tracker's name.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get editorIconSuggested;

  /// What a screen reader says for a suggested icon under the name field.
  ///
  /// In en, this message translates to:
  /// **'Suggested icon: {name}'**
  String editorIconSuggestion(String name);

  /// Heading over the icons chosen lately.
  ///
  /// In en, this message translates to:
  /// **'Recently used'**
  String get editorIconRecent;

  /// Hint of the field that takes an emoji from the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Type an emoji'**
  String get editorIconEmojiHint;

  /// Hint of the field that takes letters.
  ///
  /// In en, this message translates to:
  /// **'One or two letters'**
  String get editorIconLettersHint;

  /// Headings of the groups of icons.
  ///
  /// In en, this message translates to:
  /// **'{group, select, study{Study} work{Work} health{Health} sleep{Sleep} fitness{Sport} food{Food} drink{Drinks} faith{Faith} money{Money} home{Home} family{Family} hobbies{Hobbies} travel{Travel} technology{Technology} quit{Quitting} mood{Mood} nature{Nature} animals{Animals} vehicles{Vehicles} other{Signs}}'**
  String editorIconGroup(String group);

  /// Heading of the field list.
  ///
  /// In en, this message translates to:
  /// **'What you record'**
  String get editorFieldsTitle;

  /// Above the field types while there are no fields.
  ///
  /// In en, this message translates to:
  /// **'Choose the first thing to record.'**
  String get editorFieldsEmpty;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Add at least one field.'**
  String get editorFieldsMissing;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add a field'**
  String get editorFieldAdd;

  /// Title of the type sheet.
  ///
  /// In en, this message translates to:
  /// **'What kind of field?'**
  String get editorFieldPickType;

  /// Title of the field sheet.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get editorFieldTitle;

  /// Names of the nine field types.
  ///
  /// In en, this message translates to:
  /// **'{type, select, timeRange{Time range} timeOfDay{Time of day} duration{Duration} number{Number} yesNo{Done or not} rating{Rating} singleSelect{One choice} multiSelect{Several choices} text{Text} other{Field}}'**
  String editorFieldType(String type);

  /// What each field type holds.
  ///
  /// In en, this message translates to:
  /// **'{type, select, timeRange{A start and an end. A timer can fill it.} timeOfDay{A moment in the day, such as waking up.} duration{How long it took. A timer can fill it.} number{An amount, with a unit if you like.} yesNo{One tap when it is done.} rating{A score on a scale you set.} singleSelect{One item from your own list.} multiSelect{Any number of items from your own list.} text{A short note.} other{}}'**
  String editorFieldTypeHint(String type);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Change type'**
  String get editorFieldChangeType;

  /// Shown for a field that has entries.
  ///
  /// In en, this message translates to:
  /// **'The type stays as it is, because past entries use it.'**
  String get editorFieldTypeFixed;

  /// Label and hint.
  ///
  /// In en, this message translates to:
  /// **'Field name'**
  String get editorFieldName;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Give the field a name.'**
  String get editorFieldNameMissing;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Another field has this name.'**
  String get editorFieldNameTaken;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Remove field'**
  String get editorFieldRemove;

  /// Toast.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was removed'**
  String editorFieldRemoved(String name);

  /// Tag on the main field.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get editorFieldMain;

  /// Heading of the unit field.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get editorUnitLabel;

  /// Hint in the unit field.
  ///
  /// In en, this message translates to:
  /// **'Optional, such as pages or km'**
  String get editorUnitHint;

  /// Stepper label.
  ///
  /// In en, this message translates to:
  /// **'Highest rating'**
  String get editorRatingMax;

  /// Scale of a rating field.
  ///
  /// In en, this message translates to:
  /// **'1 to {max}'**
  String editorRatingRange(int max);

  /// Heading of the options.
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get editorOptionsLabel;

  /// Hint in an option field.
  ///
  /// In en, this message translates to:
  /// **'Choice {number}'**
  String editorOptionHint(int number);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add a choice'**
  String get editorOptionAdd;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Remove choice'**
  String get editorOptionRemove;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Add at least one choice.'**
  String get editorOptionsMissing;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Name each choice, or remove it.'**
  String get editorOptionBlank;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get editorGoalTitle;

  /// Above the choice of the main field.
  ///
  /// In en, this message translates to:
  /// **'Main field, which the goal reads'**
  String get editorGoalMainField;

  /// Goal type.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get editorGoalNone;

  /// Goal type.
  ///
  /// In en, this message translates to:
  /// **'At least'**
  String get editorGoalAtLeast;

  /// Goal type.
  ///
  /// In en, this message translates to:
  /// **'At most'**
  String get editorGoalAtMost;

  /// Goal type.
  ///
  /// In en, this message translates to:
  /// **'Between'**
  String get editorGoalBetween;

  /// Goal type for a time of day.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get editorGoalAfter;

  /// Goal type for a time of day.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get editorGoalBefore;

  /// Value of an at least goal.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get editorGoalTarget;

  /// Value of an at most goal.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get editorGoalLimit;

  /// Lower value.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get editorGoalLowest;

  /// Upper value.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get editorGoalHighest;

  /// Lower time.
  ///
  /// In en, this message translates to:
  /// **'Earliest'**
  String get editorGoalEarliest;

  /// Upper time.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get editorGoalLatest;

  /// In place of a value not entered yet.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get editorGoalSet;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Enter a value for the goal.'**
  String get editorGoalValueMissing;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'The value must be above zero.'**
  String get editorGoalValueZero;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'The lowest value is above the highest.'**
  String get editorGoalOrder;

  /// Meaning of no goal.
  ///
  /// In en, this message translates to:
  /// **'Entries are recorded without a score.'**
  String get editorGoalPreviewNone;

  /// Meaning of a yes/no tracker.
  ///
  /// In en, this message translates to:
  /// **'The day counts once you mark it done.'**
  String get editorGoalPreviewDone;

  /// Main field is text or a selection.
  ///
  /// In en, this message translates to:
  /// **'This kind of field cannot have a goal. To set one, add a number, a duration, a rating or a time.'**
  String get editorGoalPreviewUnmeasured;

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'Reach {value} or more in a day.'**
  String editorGoalPreviewAtLeast(String value);

  /// Preview example.
  ///
  /// In en, this message translates to:
  /// **'Less counts in proportion: {value} gives {percent}.'**
  String editorGoalPreviewAtLeastPart(String value, String percent);

  /// Preview of the inverse goal.
  ///
  /// In en, this message translates to:
  /// **'Stay at {value} or less in a day.'**
  String editorGoalPreviewAtMost(String value);

  /// Preview example of the inverse goal.
  ///
  /// In en, this message translates to:
  /// **'Within the limit the day counts in full. Above it the score falls: {value} gives {percent}.'**
  String editorGoalPreviewAtMostPart(String value, String percent);

  /// Preview of an at most zero goal.
  ///
  /// In en, this message translates to:
  /// **'Keep the day at zero. Anything above it gives {percent}.'**
  String editorGoalPreviewZero(String percent);

  /// Second line of the inverse goal.
  ///
  /// In en, this message translates to:
  /// **'A day with nothing logged does not count, so log 0 when there was none.'**
  String get editorGoalPreviewLogZero;

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'Stay between {lower} and {upper} in a day. The further outside, the lower the score.'**
  String editorGoalPreviewBetween(String lower, String upper);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The average rating of the day should be {value} out of {max}, or higher.'**
  String editorGoalPreviewRatingAtLeast(String value, String max);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The average rating of the day should be {value} out of {max}, or lower.'**
  String editorGoalPreviewRatingAtMost(String value, String max);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The average rating of the day should be between {lower} and {upper} out of {max}.'**
  String editorGoalPreviewRatingBetween(String lower, String upper, String max);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The time should be {time} or later.'**
  String editorGoalPreviewTimeAfter(String time);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The time should be {time} or earlier.'**
  String editorGoalPreviewTimeBefore(String time);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The time should fall between {lower} and {upper}.'**
  String editorGoalPreviewTimeBetween(String lower, String upper);

  /// When the tracker already has entries.
  ///
  /// In en, this message translates to:
  /// **'Past days keep the goal they were logged with.'**
  String get editorGoalHistory;

  /// Hours inside a sentence. Arabic: genitive or accusative.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String editorHours(int count);

  /// Minutes inside a sentence. Arabic: genitive or accusative.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String editorMinutes(int count);

  /// Joins two items, or a list and its last item.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String editorPairJoin(String first, String second);

  /// Joins the earlier items of a list.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}'**
  String editorListSeparator(String first, String second);

  /// Joins the items of a sentence list before the last one. Arabic repeats the conjunction.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}'**
  String editorListMiddle(String first, String second);

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get editorScheduleTitle;

  /// Schedule type.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get editorScheduleDaily;

  /// Schedule type.
  ///
  /// In en, this message translates to:
  /// **'Chosen days'**
  String get editorScheduleWeekdays;

  /// Schedule type.
  ///
  /// In en, this message translates to:
  /// **'Times a week'**
  String get editorScheduleWeekly;

  /// Schedule type.
  ///
  /// In en, this message translates to:
  /// **'Every few days'**
  String get editorScheduleInterval;

  /// In place of the schedule while there is no goal.
  ///
  /// In en, this message translates to:
  /// **'Set a goal first, then choose the days it is due.'**
  String get editorScheduleNeedsGoal;

  /// Stepper label.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get editorScheduleTimesLabel;

  /// Value of the times stepper.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{once} =2{twice} other{{count} times}}'**
  String editorScheduleTimes(int count);

  /// Stepper label.
  ///
  /// In en, this message translates to:
  /// **'Repeat every'**
  String get editorScheduleGap;

  /// Value of the interval stepper, after "every".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String editorScheduleDays(int count);

  /// Row that opens the date wheel.
  ///
  /// In en, this message translates to:
  /// **'First day'**
  String get editorScheduleStart;

  /// The present day in the date wheel.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String editorScheduleToday(String date);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'The goal is due every day.'**
  String get editorSchedulePreviewDaily;

  /// Preview. days is a list of weekday names.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{The goal is due on {days}.}}'**
  String editorSchedulePreviewWeekdays(int count, String days);

  /// Preview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The goal is due once a week, on any day.} =2{The goal is due twice a week, on any days.} other{The goal is due {count} times a week, on any days.}}'**
  String editorSchedulePreviewWeekly(int count);

  /// Preview. dates is a list of dates.
  ///
  /// In en, this message translates to:
  /// **'The next days are {dates}.'**
  String editorSchedulePreviewInterval(String dates);

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day.'**
  String get editorScheduleNoDays;

  /// Heading of the last group.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get editorDetailsTitle;

  /// Row and sheet title.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get editorCategory;

  /// No category.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get editorCategoryNone;

  /// Label and hint.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get editorCategoryNew;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Entries per day'**
  String get editorEntryMode;

  /// Entries per day.
  ///
  /// In en, this message translates to:
  /// **'One'**
  String get editorEntryOnce;

  /// Entries per day.
  ///
  /// In en, this message translates to:
  /// **'Several'**
  String get editorEntryMany;

  /// Explains one entry per day.
  ///
  /// In en, this message translates to:
  /// **'Logging again on the same day replaces what was there.'**
  String get editorEntryOnceHint;

  /// Explains several entries per day.
  ///
  /// In en, this message translates to:
  /// **'Every entry of the day is kept.'**
  String get editorEntryManyHint;

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Show on timeline'**
  String get editorTimeline;

  /// Under the switch.
  ///
  /// In en, this message translates to:
  /// **'Its time ranges and timer sessions appear on the line of the day.'**
  String get editorTimelineHint;

  /// Stepper button.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get editorIncrease;

  /// Stepper button.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get editorDecrease;

  /// Number pad key.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get editorPadDelete;

  /// Number pad key.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get editorPadPoint;

  /// Button: create a tracker.
  ///
  /// In en, this message translates to:
  /// **'New tracker'**
  String get trackersNew;

  /// Filter: trackers in use.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get trackersFilterActive;

  /// Filter: archived trackers.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get trackersFilterArchived;

  /// Filter: trackers deleted in the last 30 days.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get trackersFilterDeleted;

  /// Empty state of the active list.
  ///
  /// In en, this message translates to:
  /// **'There are no trackers yet. Create one for anything you want to follow.'**
  String get trackersEmptyActive;

  /// Empty state of the archived list.
  ///
  /// In en, this message translates to:
  /// **'No archived trackers. Archive one to put it aside and keep its history.'**
  String get trackersEmptyArchived;

  /// Empty state of the recently deleted list.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted in the last 30 days.'**
  String get trackersEmptyDeleted;

  /// Under the recently deleted list.
  ///
  /// In en, this message translates to:
  /// **'Deleted items stay here for 30 days, then they are removed for good.'**
  String get trackersDeletedFooter;

  /// Second line of a deleted item.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Removed for good today} =1{Removed for good tomorrow} other{Removed for good in {days} days}}'**
  String trackersDeletedDaysLeft(int days);

  /// Heading of the trackers that have no category, and the choice that clears it.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get trackersNoCategory;

  /// Shown inside a category that holds no trackers.
  ///
  /// In en, this message translates to:
  /// **'No trackers here yet'**
  String get trackersCategoryEmpty;

  /// Accessibility label of the button that opens a tracker's actions.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String trackersMore(String name);

  /// Action: open the tracker's statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get trackersStatistics;

  /// Action: make a copy of the tracker.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get trackersDuplicate;

  /// Name of a duplicated tracker.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String trackersCopyName(String name);

  /// Name of a duplicated tracker when the plain copy name is taken.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy {number})'**
  String trackersCopyNameNumbered(String name, int number);

  /// Action: choose the tracker's category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get trackersCategory;

  /// Action: put the tracker aside.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get trackersArchive;

  /// Action: bring an archived tracker back into use.
  ///
  /// In en, this message translates to:
  /// **'Return to active'**
  String get trackersUnarchive;

  /// Action: bring a deleted item back.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trackersRestore;

  /// Accessibility action: move the item one place up.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get trackersMoveUp;

  /// Accessibility action: move the item one place down.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get trackersMoveDown;

  /// Toast after archiving, with an undo button.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is archived'**
  String trackersArchivedToast(String name);

  /// Toast after un-archiving, with an undo button.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is active again'**
  String trackersUnarchivedToast(String name);

  /// Toast after deleting a tracker, with an undo button.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is deleted'**
  String trackersDeletedToast(String name);

  /// Heading and button: manage the categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get trackersCategories;

  /// Under the list of categories.
  ///
  /// In en, this message translates to:
  /// **'Hold a category and drag it to change the order.'**
  String get trackersCategoriesHint;

  /// Shown when there are no categories.
  ///
  /// In en, this message translates to:
  /// **'Categories group your trackers, such as study or health.'**
  String get trackersCategoriesEmpty;

  /// Button and heading: create a category.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get trackersCategoryNew;

  /// Heading of the sheet that renames or deletes a category.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get trackersCategoryRename;

  /// Label and hint of the category name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get trackersCategoryName;

  /// Shown when the category name is in use.
  ///
  /// In en, this message translates to:
  /// **'There is already a category with this name.'**
  String get trackersCategoryNameTaken;

  /// Shown when saving a category without a name.
  ///
  /// In en, this message translates to:
  /// **'Write a name first.'**
  String get trackersCategoryNameEmpty;

  /// Button: delete the category.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get trackersCategoryDelete;

  /// Toast after deleting a category, with an undo button.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is deleted. {count, plural, =0{It had no trackers.} =1{Its tracker has no category now.} other{Its trackers have no category now.}}'**
  String trackersCategoryDeletedToast(String name, int count);

  /// How many trackers a category holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No trackers} =1{1 tracker} other{{count} trackers}}'**
  String trackersCount(int count);

  /// What a tracker measures: a start and an end.
  ///
  /// In en, this message translates to:
  /// **'From–to time'**
  String get trackersMeasureTimeRange;

  /// What a tracker measures: a clock time.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get trackersMeasureTimeOfDay;

  /// What a tracker measures: a length of time.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get trackersMeasureDuration;

  /// What a tracker measures: a number without a unit.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get trackersMeasureNumber;

  /// What a tracker measures: a number with the user's unit.
  ///
  /// In en, this message translates to:
  /// **'Number ({unit})'**
  String trackersMeasureNumberUnit(String unit);

  /// What a tracker measures: yes or no.
  ///
  /// In en, this message translates to:
  /// **'Done or not'**
  String get trackersMeasureYesNo;

  /// What a tracker measures: a rating.
  ///
  /// In en, this message translates to:
  /// **'Rating out of {max}'**
  String trackersMeasureRating(int max);

  /// What a tracker measures: one of the user's options.
  ///
  /// In en, this message translates to:
  /// **'One choice'**
  String get trackersMeasureSingle;

  /// What a tracker measures: any of the user's options.
  ///
  /// In en, this message translates to:
  /// **'Several choices'**
  String get trackersMeasureMulti;

  /// What a tracker records: free text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get trackersMeasureText;

  /// A goal to reach.
  ///
  /// In en, this message translates to:
  /// **'At least {value}'**
  String trackersGoalAtLeast(String value);

  /// A limit to stay under.
  ///
  /// In en, this message translates to:
  /// **'At most {value}'**
  String trackersGoalAtMost(String value);

  /// A goal between two values.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String trackersGoalBetween(String from, String to);

  /// A time-of-day goal: not before.
  ///
  /// In en, this message translates to:
  /// **'At {time} or later'**
  String trackersGoalFromTime(String time);

  /// A time-of-day goal: not after.
  ///
  /// In en, this message translates to:
  /// **'By {time}'**
  String trackersGoalByTime(String time);

  /// A daily schedule.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get trackersScheduleDaily;

  /// A number of times each week.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once a week} =2{Twice a week} other{{count} times a week}}'**
  String trackersScheduleWeekly(int count);

  /// A schedule of every N days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every day} =2{Every other day} other{Every {count} days}}'**
  String trackersScheduleEvery(int count);

  /// Short weekday name; d1 is Monday, d7 is Sunday.
  ///
  /// In en, this message translates to:
  /// **'{day, select, d1{Mon} d2{Tue} d3{Wed} d4{Thu} d5{Fri} d6{Sat} other{Sun}}'**
  String trackersWeekdayShort(String day);

  /// Three or more weekdays in a row, by their short names.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String trackersWeekdayRange(String from, String to);

  /// Between the items of a list, such as weekdays.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get trackersListComma;

  /// trackers: trackersDragHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold a tracker to drag it.'**
  String get trackersDragHint;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
