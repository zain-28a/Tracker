import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../ui/controls/controls.dart';
import 'account_page.dart';
import 'account_text.dart';
import 'cloud_account.dart';

/// The way from the settings to the account: who is signed in, and how the sync
/// stands.
class AccountSection extends StatelessWidget {
  /// Creates the section for [account].
  const AccountSection({super.key, required this.account});

  /// The account.
  final CloudAccount account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: account,
    builder: (context, _) {
      final l10n = context.l10n;
      final email = account.email;
      return GroupedList(
        header: l10n.accountSection,
        children: <Widget>[
          GroupedRow(
            title: email == null ? l10n.accountRowSignedOut : AppFormat.ltr(email),
            subtitle: email == null && account.problem == null
                ? l10n.accountRowSignedOutHint
                : syncText(context, account),
            showChevron: true,
            onPressed: () => unawaited(
              pushPage<void>(Navigator.of(context), (_) => AccountPage(account: account)),
            ),
          ),
        ],
      );
    },
  );
}
