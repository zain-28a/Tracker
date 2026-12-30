// The account in the settings, in both languages.

import 'package:disciline/core/l10n/l10n.dart';
import 'package:disciline/features/account/account_page.dart';
import 'package:disciline/features/account/account_section.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/material.dart' show EditableText, TextField;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';
import '../settings/support.dart';
import 'account_harness.dart';

void main() {
  testWidgets('a build without a cloud service shows nothing of it', (tester) async {
    final l10n = await pumpSettings(tester, testServices());
    expect(find.byType(AccountSection), findsNothing);
    expect(find.text(l10n.accountSection), findsNothing);
  });

  for (final language in languages) {
    Future<(AccountHarness, AppLocalizations)> open(WidgetTester tester) async {
      final h = (await tester.runAsync(() => AccountHarness.open(language: language)))!;
      h.service.addUser('a@b.co', 'secret1');
      await tester.runAsync(h.account.start);
      final l10n = await pumpSettings(tester, h.services);
      await tapText(tester, l10n.accountRowSignedOut);
      expect(find.byType(AccountPage), findsOneWidget);
      return (h, l10n);
    }

    Future<void> fill(WidgetTester tester, String email, String password) async {
      await tester.enterText(find.byType(EditableText).at(0), email);
      await tester.enterText(find.byType(EditableText).at(1), password);
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.tap(find.byType(PrimaryButton));
      await settle(tester);
    }

    testWidgets('sign in, sync, sign out ($language)', (tester) async {
      final (h, l10n) = await open(tester);
      expect(find.text(l10n.accountMergeNote), findsOneWidget);
      await fill(tester, 'a@b.co', 'wrong');
      await submit(tester);
      expect(find.text(l10n.accountProblemCredentials), findsOneWidget);
      await fill(tester, 'a@b.co', 'secret1');
      await submit(tester);
      expect(find.textContaining('a@b.co'), findsOneWidget);
      expect(find.text(l10n.accountSignedInAs), findsOneWidget);
      final before = h.syncs;
      await tapText(tester, l10n.accountSyncNow);
      expect(h.syncs, before + 1);
      h.service.isOnline = false;
      await tapText(tester, l10n.accountSyncNow);
      expect(find.text(l10n.accountProblemOffline), findsOneWidget);
      await tapText(tester, l10n.accountSignOut);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text(l10n.accountProblemOffline), findsNothing);
      h.account.dispose();
    });

    testWidgets('create an account that has to be confirmed ($language)', (tester) async {
      final (h, l10n) = await open(tester);
      h.service.confirmsEmails = true;
      await tapText(tester, l10n.accountSignUp);
      await fill(tester, 'new', 'secret1');
      await submit(tester);
      expect(find.text(l10n.accountProblemEmail), findsOneWidget);
      await fill(tester, 'new@b.co', 'secret1');
      await submit(tester);
      expect(find.text(l10n.accountProblemPassword), findsOneWidget);
      expect(h.service.requests, isEmpty);
      await fill(tester, 'new@b.co', 'a long secret');
      await submit(tester);
      expect(find.textContaining('new@b.co'), findsWidgets);
      expect(h.account.isSignedIn, isFalse);
      await submit(tester);
      expect(find.text(l10n.accountProblemUnconfirmed), findsOneWidget);
      h.service.confirm('new@b.co');
      await submit(tester);
      expect(h.account.isSignedIn, isTrue);
      h.account.dispose();
    });

    testWidgets('a forgotten password ($language)', (tester) async {
      final (h, l10n) = await open(tester);
      await tester.enterText(find.byType(EditableText).at(0), 'a@b.co');
      await tapText(tester, l10n.accountForgot);
      await submit(tester);
      expect(find.textContaining('a@b.co'), findsOneWidget);
      await fill(tester, '000000', 'short');
      await submit(tester);
      expect(find.text(l10n.accountProblemPassword), findsOneWidget);
      await fill(tester, '000000', 'a new secret');
      await submit(tester);
      expect(find.text(l10n.accountProblemCode), findsOneWidget);
      await fill(tester, h.service.codes['a@b.co']!, 'a new secret');
      await submit(tester);
      expect(find.text(l10n.accountSignedInAs), findsOneWidget);
      h.account.dispose();
    });

    testWidgets('delete the account ($language)', (tester) async {
      final (h, l10n) = await open(tester);
      await fill(tester, 'a@b.co', 'secret1');
      await submit(tester);
      await tapText(tester, l10n.accountDelete);
      expect(find.text(l10n.accountDeleteIntro), findsOneWidget);
      await tapText(tester, l10n.actionCancel);
      await tapText(tester, l10n.accountDelete);
      await submit(tester);
      expect(find.text(l10n.accountProblemPasswordEmpty), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'wrong');
      await submit(tester);
      expect(find.text(l10n.accountProblemPasswordWrong), findsOneWidget);
      expect(h.service.has('a@b.co'), isTrue);
      await tester.enterText(find.byType(EditableText), 'secret1');
      await submit(tester);
      expect(find.text(l10n.accountDeleted), findsOneWidget);
      expect(h.service.has('a@b.co'), isFalse);
      h.account.dispose();
    });

    testWidgets('fits a small phone with large text ($language)', (tester) async {
      final h = (await tester.runAsync(() => AccountHarness.open(language: language)))!;
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpApp(tester, AccountPage(account: h.account), services: h.services);
      await settle(tester);
      expect(tester.takeException(), isNull);
      h.account.dispose();
    });
  }

  testWidgets('the password can be shown, and records of another account are asked about', (
    tester,
  ) async {
    final h = (await tester.runAsync(AccountHarness.open))!;
    h.service
      ..addUser('a@b.co', 'secret1')
      ..addUser('c@b.co', 'secret1');
    await tester.runAsync(() async {
      await h.data.addTracker();
      await h.account.start();
      await h.account.signIn('a@b.co', 'secret1');
      while (h.account.isSyncing) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      await h.account.signOut();
    });
    await pumpApp(tester, AccountPage(account: h.account), services: h.services);
    await settle(tester);
    final l10n = tester.element(find.byType(AccountPage)).l10n;
    EditableText password() => tester.widget(find.byType(EditableText).at(1));
    expect(password().obscureText, isTrue);
    await tapText(tester, l10n.accountPasswordShow);
    expect(password().obscureText, isFalse);
    await tester.enterText(find.byType(EditableText).at(0), 'c@b.co');
    await tester.enterText(find.byType(EditableText).at(1), 'secret1');
    await tester.tap(find.byType(PrimaryButton));
    await settle(tester);
    expect(find.text(l10n.accountProblemOther), findsOneWidget);
    expect(h.service.of('c@b.co').contents, isEmpty);
    await tapText(tester, l10n.accountAddHere);
    expect(find.text(l10n.accountProblemOther), findsNothing);
    expect(h.service.of('c@b.co').contents, hasLength(1));
    h.account.dispose();
  });
}
