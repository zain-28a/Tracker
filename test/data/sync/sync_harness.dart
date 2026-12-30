// Devices that share an account, for the sync tests.

import 'dart:convert';

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sync/change_log.dart';
import 'package:disciline/data/sync/sync_engine.dart';
import 'package:disciline/domain/sync/sync_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast.dart';

import '../../support/data_harness.dart';
import '../../support/fake_remote_store.dart';

/// One device: its data, services and clock, and its way to the account.
class Device {
  Device._(this.data, this.remote, this.engine);

  static Future<Device> open(
    FakeAccount account, {
    AppSettings settings = const AppSettings(),
    String ids = '',
  }) async {
    final data = await DataHarness.open(settings: settings, idPrefix: ids);
    addTearDown(data.repositories.close);
    return over(data, account);
  }

  static Device over(DataHarness data, FakeAccount account, {int pageSize = 500}) => Device._(
    data,
    FakeRemoteStore(account),
    SyncEngine(
      repositories: data.repositories,
      images: data.services.noteImages,
      settings: data.services.settings,
      clock: data.clock,
      pageSize: pageSize,
    ),
  );

  final DataHarness data;
  final FakeRemoteStore remote;
  final SyncEngine engine;

  Future<SyncReport> sync() => engine.sync(remote);

  /// Every synced record here, as `kind/id`, with its JSON.
  Future<Map<String, Object?>> contents() async => <String, Object?>{
    for (final kind in SyncKind.values)
      for (final record in await ChangeLog.storeOf(kind).find(data.repositories.database))
        '${kind.store}/${record.key}': jsonDecode(jsonEncode(record.value)),
  };
}

/// Two devices, `a` and `b`, with one account and clocks that show the same.
class Pair {
  Pair._(this.account, this.a, this.b);

  static Future<Pair> open() async {
    final account = FakeAccount(FixedClock(DateTime(2026, 12, 10, 12)));
    return Pair._(
      account,
      await Device.open(account, ids: 'a-'),
      await Device.open(account, ids: 'b-'),
    );
  }

  final FakeAccount account;
  final Device a;
  final Device b;

  /// Moves all three clocks.
  void goTo(int day, [int hour = 12, int minute = 0]) {
    a.data.goTo(day, hour, minute);
    b.data.goTo(day, hour, minute);
    account.clock.time = DateTime(2026, 12, day, hour, minute);
  }

  /// Syncs until both have seen each other's changes, and checks that they and
  /// the account hold the same, with nothing left to send.
  Future<void> settle() async {
    await a.sync();
    await b.sync();
    await a.sync();
    await b.sync();
    await expectSame();
  }

  Future<void> expectSame() async {
    final there = <String, Object?>{
      for (final MapEntry(:key, :value) in account.contents.entries) key: ?value,
    };
    expect(await a.contents(), there, reason: 'a and the account');
    expect(await b.contents(), there, reason: 'b and the account');
    expect(await a.engine.records.hasPending(), isFalse, reason: 'a waits');
    expect(await b.engine.records.hasPending(), isFalse, reason: 'b waits');
  }
}
