# health

Sleep and heart rate from a watch, read from Android's Health Connect (a Redmi watch gets there
through Mi Fitness). Read only, off until switched on in Settings, and only on Android: elsewhere
nothing of it is shown. What is read is not stored, exported or sent anywhere, except the sleep of a
tracker the user links to it (`auto_fill/`). Sleep is not on the timeline (owner decision 25).

Android stops showing the permission screen after the second refusal, and the plugin then only answers
"no". After asking in vain the button opens the pages of Health Connect instead. A failed reading shows its
error code (`core/error_detail.dart`); sleep and heart rate fail apart.

- `health_section.dart`: `HealthSection`, the switch and the state of the connection on Settings.
- `health_tile.dart`: `HealthTile`, under Analytics.
- `health_screen.dart`: `HealthScreen`, the last seven logical days.
- `health_controller.dart`: `HealthController`, one reading and its states.

The source is behind `data/health/health_source.dart`; tests use a fake of it. The rules of the days
are in `domain/health/health_data.dart`: a sleep belongs whole to the logical day it began on.
