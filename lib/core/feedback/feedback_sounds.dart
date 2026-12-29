import 'feedback_service.dart';

/// Plays the optional sound of an outcome.
///
/// The app ships no sounds yet, so [SilentFeedbackSounds] is the only
/// implementation. A real one plugs into `PlatformFeedbackService(sounds:)`
/// and is called only when the user has turned sounds on, and only for the
/// tokens in [tokens].
abstract interface class FeedbackSounds {
  /// The only events that may ever sound. Ticks, presses, selections and drags
  /// stay silent.
  static const Set<FeedbackToken> tokens = <FeedbackToken>{
    FeedbackToken.timerStart,
    FeedbackToken.timerStop,
    FeedbackToken.success,
    FeedbackToken.error,
    FeedbackToken.milestone,
    FeedbackToken.celebrate,
  };

  /// Plays the sound of [token].
  void play(FeedbackToken token);
}

/// Plays nothing.
class SilentFeedbackSounds implements FeedbackSounds {
  /// Creates the silent player.
  const SilentFeedbackSounds();

  @override
  void play(FeedbackToken token) {}
}
