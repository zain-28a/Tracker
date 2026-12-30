// A device with an account service, for the account tests.

import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/data/cloud/cloud_session.dart';
import 'package:disciline/data/cloud/supabase_auth.dart';
import 'package:disciline/data/sync/sync_engine.dart';
import 'package:disciline/features/account/cloud_account.dart';

import '../../support/data_harness.dart';
import '../../support/fake_supabase.dart';

/// One device of a [FakeSupabase].
class AccountHarness {
  AccountHarness._(this.data, this.service, this.store, this.account, this.services);

  /// Opens a device with an empty database. It shares [service] when given.
  static Future<AccountHarness> open({FakeSupabase? service, String language = 'en'}) async {
    final data = await DataHarness.open(settings: AppSettings(languageCode: language));
    final cloud = service ?? FakeSupabase(data.clock);
    final store = MemorySessionStore();
    final account = accountOver(data, cloud, store);
    final base = data.services;
    return AccountHarness._(
      data,
      cloud,
      store,
      account,
      AppServices(
        clock: base.clock,
        feedback: base.feedback,
        settings: base.settings,
        glassQuality: base.glassQuality,
        repositories: base.repositories,
        ids: base.ids,
        cloud: account,
      ),
    );
  }

  /// The account of [data] with [service], as after a restart of the app.
  static CloudAccount accountOver(DataHarness data, FakeSupabase service, SessionStore store) =>
      CloudAccount(
        auth: SupabaseAuth(
          config: FakeSupabase.config,
          client: service.client(),
          store: store,
          clock: data.clock,
        ),
        engine: SyncEngine(
          repositories: data.repositories,
          images: data.services.noteImages,
          settings: data.services.settings,
          clock: data.clock,
        ),
        changes: data.repositories.changeLog,
        clock: data.clock,
      );

  final DataHarness data;
  final FakeSupabase service;
  final MemorySessionStore store;
  final CloudAccount account;

  /// The services of [data] with [account] among them.
  final AppServices services;

  /// The requests to the functions so far.
  int get syncs => service.requests.where((r) => r.url.path.endsWith('sync_pull')).length;
}
