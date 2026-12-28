import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/logical_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults are the owner\'s choices', () {
    const settings = AppSettings();
    expect(settings.languageCode, isNull);
    expect(settings.dayStartHour, 5);
    expect(settings.haptics, HapticsLevel.full);
    expect(settings.soundsEnabled, isFalse);
    expect(settings.glassQuality, GlassQuality.refractive);
    expect(settings.motion, MotionPreference.system);
    expect(settings.logicalDay, const LogicalDay());
  });

  test('round-trips through a map', () {
    const settings = AppSettings(
      languageCode: 'ar',
      dayStartHour: 3,
      haptics: HapticsLevel.light,
      soundsEnabled: true,
      glassQuality: GlassQuality.frosted,
      motion: MotionPreference.reduced,
    );
    expect(AppSettings.fromMap(settings.toMap()), settings);
    expect(AppSettings.fromMap(const AppSettings().toMap()), const AppSettings());
  });

  test('damaged or unknown values fall back to the defaults', () {
    final settings = AppSettings.fromMap(const <String, Object?>{
      'languageCode': 'fr',
      'dayStartHour': 99,
      'haptics': 'strong',
      'soundsEnabled': 'yes',
      'glassQuality': 7,
      'somethingNew': true,
    });
    expect(settings, const AppSettings());
  });

  test('copyWith can return to the device language', () {
    const arabic = AppSettings(languageCode: 'ar');
    expect(arabic.copyWith(dayStartHour: 4).languageCode, 'ar');
    expect(arabic.copyWith(followDeviceLanguage: true).languageCode, isNull);
  });

  test('the controller notifies once per change and saves in order', () async {
    final store = MemorySettingsStore();
    final controller = await SettingsController.load(store);
    var notified = 0;
    controller.addListener(() => notified++);

    final first = controller.update((s) => s.copyWith(dayStartHour: 4));
    expect(controller.value.dayStartHour, 4, reason: 'the value changes at once');
    final second = controller.update((s) => s.copyWith(languageCode: 'ar'));
    await controller.update((s) => s);
    await Future.wait(<Future<void>>[first, second]);

    expect(notified, 2);
    final reloaded = await SettingsController.load(store);
    expect(reloaded.value, const AppSettings(dayStartHour: 4, languageCode: 'ar'));
  });
}
