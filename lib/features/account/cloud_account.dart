import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/time/clock.dart';
import '../../data/sync/change_log.dart';
import '../../data/sync/remote_store.dart';
import '../../data/sync/sync_engine.dart';
import '../../data/cloud/cloud_exception.dart';
import '../../data/cloud/cloud_session.dart';
import '../../data/cloud/supabase_auth.dart';
import '../../data/cloud/supabase_remote_store.dart';

/// The user's account and the sync with it, as the app sees them.
///
/// While someone is signed in it syncs by itself: when the app starts or comes
/// back to the front, shortly after a change, now and then while it is open, and
/// when it is left with something unsent. A sync that fails says so in [problem]
/// and is tried again at the next of these.
class CloudAccount extends ChangeNotifier {
  /// Creates the account. Nothing happens before [start].
  CloudAccount({
    required this._auth,
    required this._engine,
    required this._changes,
    required this._clock,
  });

  final SupabaseAuth _auth;
  final SyncEngine _engine;
  final ChangeLog _changes;
  final Clock _clock;

  /// How long after a change it is sent. Changes in a row go together.
  static const Duration changeDelay = Duration(seconds: 5);

  /// How often an open app asks for changes made elsewhere.
  static const Duration interval = Duration(minutes: 5);

  AppLifecycleListener? _lifecycle;
  Timer? _soon;
  Timer? _regular;
  bool _isSyncing = false;
  bool _again = false;
  bool _isDisposed = false;
  bool _isDeleting = false;
  bool _wasDeleted = false;
  Future<void>? _running;
  CloudProblem? _problem;
  DateTime? _syncedAt;

  /// The address of the account, or `null` when nobody is signed in.
  String? get email => _auth.session?.email;

  /// Whether someone is signed in.
  bool get isSignedIn => _auth.session != null;

  /// Whether a forgotten password can be replaced from here.
  bool get resetsPasswords => _auth.config.resetsPasswords;

  /// Whether the account was deleted just now.
  bool get wasDeleted => _wasDeleted;

  /// Whether a sync is running.
  bool get isSyncing => _isSyncing;

  /// Why the last sync did not go through, or `null` when it did.
  CloudProblem? get problem => _problem;

  /// When the last sync went through, or `null`.
  DateTime? get syncedAt => _syncedAt;

  /// Takes up the last session and begins to sync. Needs no network.
  Future<void> start() async {
    await _auth.restore();
    _syncedAt = await _engine.records.syncedAt();
    if (_isDisposed) return;
    _changes.onChange = _onChange;
    _lifecycle = AppLifecycleListener(onShow: _onShow, onHide: _onHide);
    _begin();
    _notify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _changes.onChange = null;
    _lifecycle?.dispose();
    _stop();
    super.dispose();
  }

  /// Opens an account. Returns whether the user is signed in; if not, the address
  /// has to be confirmed first. Throws a [CloudException].
  Future<bool> signUp(String email, String password) async {
    if (await _auth.signUp(email.trim(), password) == null) return false;
    await _onSignedIn();
    return true;
  }

  /// Signs in. Throws a [CloudException].
  Future<void> signIn(String email, String password) async {
    await _auth.signIn(email.trim(), password);
    await _onSignedIn();
  }

  /// Has a code sent to [email] for [resetPassword]. Throws a [CloudException].
  Future<void> requestPasswordReset(String email) => _auth.requestPasswordReset(email.trim());

  /// Gives the account [email] a new password, with the [code] from the email, and
  /// signs in. Its other devices are signed out. Throws a [CloudException].
  Future<void> resetPassword(String email, String code, String password) async {
    await _auth.resetPassword(email.trim(), code.trim(), password);
    await _onSignedIn();
  }

  /// Deletes the account with everything it holds in the cloud. The records on this
  /// device stay. Throws a [CloudException] when it did not succeed; the account is
  /// then still there, and what it lost is sent again by the next sync.
  Future<void> deleteAccount(String password) async {
    if (_isDeleting) return;
    _isDeleting = true;
    _stop();
    try {
      await _running;
      await _auth.confirm(password);
      // First, so that the app may be closed at any point after it.
      await _engine.forgetAccount();
      final remote = SupabaseRemoteStore(_auth);
      await remote.deletePictures();
      await remote.deleteAccount();
      await _auth.forget();
      _problem = null;
      _syncedAt = null;
      _wasDeleted = true;
    } finally {
      _isDeleting = false;
      _begin();
      _notify();
    }
  }

  /// Signs out on this device. The records stay here.
  Future<void> signOut() async {
    _stop();
    _problem = null;
    final done = _auth.signOut();
    _notify();
    await done;
  }

  Future<void> _onSignedIn() async {
    _problem = null;
    _wasDeleted = false;
    _syncedAt = null;
    if (await _engine.records.accountId() == _auth.session?.userId) {
      _syncedAt = await _engine.records.syncedAt();
    }
    _begin();
    _notify();
  }

  /// Answers [CloudProblem.otherAccount]: the records here are added to this
  /// account too.
  Future<void> addToThisAccount() async {
    await _engine.forgetAccount();
    await sync();
  }

  /// Syncs now. Never throws: how it went is in [problem].
  Future<void> sync() async {
    if (!isSignedIn || _isDisposed || _isDeleting) return;
    _soon?.cancel();
    if (_isSyncing) {
      // What changed since the running one began is not in it.
      _again = true;
      return;
    }
    _isSyncing = true;
    _notify();
    final done = Completer<void>();
    _running = done.future;
    try {
      do {
        _again = false;
        _problem = await _syncOnce();
      } while (_again && _problem == null && isSignedIn && !_isDisposed && !_isDeleting);
    } finally {
      _isSyncing = false;
      _running = null;
      done.complete();
      _notify();
    }
  }

  Future<CloudProblem?> _syncOnce() async {
    final CloudSession? session = _auth.session;
    if (session == null) return null;
    try {
      await _engine.sync(SupabaseRemoteStore(_auth));
      _syncedAt = _clock.now();
      return null;
    } on CloudException catch (error) {
      // Signed out by the user meanwhile, or signed in to another account:
      // nothing to report.
      final left = isSignedIn ? _auth.session!.userId != session.userId : _regular == null;
      if (error.problem == CloudProblem.sessionEnded && left) return null;
      if (!isSignedIn) _stop();
      debugPrint('Sync: $error');
      return error.problem;
    } on SyncOtherAccountException {
      return CloudProblem.otherAccount;
    } on SyncNeedsUpdateException {
      return CloudProblem.needsUpdate;
    } on Exception catch (error) {
      // Only the kind: what it says may quote a record.
      debugPrint('Sync: ${error.runtimeType}');
      return CloudProblem.service;
    }
  }

  void _begin() {
    if (!isSignedIn || _isDisposed || _isDeleting) return;
    _regular?.cancel();
    _regular = Timer.periodic(interval, (_) => unawaited(sync()));
    unawaited(sync());
  }

  void _stop() {
    _soon?.cancel();
    _regular?.cancel();
    _regular = null;
  }

  void _onShow() {
    if (_regular == null) _begin();
  }

  void _onHide() {
    _stop();
    unawaited(_sendRest());
  }

  Future<void> _sendRest() async {
    if (isSignedIn && await _engine.records.hasPending()) await sync();
  }

  void _onChange() {
    // The sync's own changes are noted too; it sends them itself.
    if (!isSignedIn || _regular == null || _isSyncing) {
      _again = _isSyncing;
      return;
    }
    _soon?.cancel();
    _soon = Timer(changeDelay, () => unawaited(sync()));
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }
}
