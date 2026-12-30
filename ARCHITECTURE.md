# Architecture

Flutter, one codebase for Android, iOS and the web. Local-first: every record lives on the device, and
with an account it is also kept in the cloud and synced between devices. No state-management package.

## Layers

| Folder | What it holds | May import |
| --- | --- | --- |
| `lib/domain` | Models, scoring, timer, export formats. Pure Dart. | `core/time` |
| `lib/data` | Repositories behind interfaces (sembast: a file on devices, IndexedDB on the web) and the services, which are the use cases. | `domain`, `core` |
| `lib/core` | Theme tokens, motion, haptics, time, settings, strings helpers. | nothing above it |
| `lib/ui` | Shared widgets: `glass`, `depth`, `controls`, `sheets`, `charts`, `navigation`, `ink`, `timeline`. No features. | `core` |
| `lib/features` | One folder per screen, with its logic, widgets and string fragments. | all of the above |
| `lib/app` | Start-up and `AppScope`, which hands the services to every screen. | all of the above |

Most folders have a `README.md`; the `docs/contracts*.md` files list the public APIs.

## How data flows

Screens listen to repository **streams** and call **services** to change anything. A controller
(`ChangeNotifier`) turns the streams into one immutable snapshot or report, and widgets draw that.
Services that read, decide and write take turns: in lanes (`service_lanes.dart`, `task_lane.dart`) or in
a serial queue (`serial_queue.dart`). An import holds all of them, so that neither overlapping taps
nor an import ever decide on old data.

## Rules that shape the code

- **Logical day.** A day runs from 05:00 to 05:00 (a setting). Always ask `LogicalDay` with the
  injected `Clock`; never call `DateTime.now()`. Weeks start on `kWeekStart`, Sunday.
- **History stays.** An entry carries a snapshot of the rules it was logged under, and a tracker keeps
  its revisions, so changing a goal never rescores the past.
- **A timer is a start instant.** Elapsed time is worked out when asked for, which is why it survives
  a restart. Any number of timers run at once, at most one per tracker (`TimerService`) and one per
  task (`TaskTimerService`).
- **Deletes are soft**, with an undo toast, and purged after 30 days.
- **Changes are noted for the sync** by `ChangeLog`, inside the transaction that makes them; nothing that
  writes has to know. Conflicts follow one rule, in `docs/sync-design.md`. A new kind of record is added to
  `SyncKind`.
- **The cloud is optional.** Its address and key are given at build time (`CloudConfig`); without them
  `AppServices.cloud` is `null`. `RemoteStore` is all the sync knows of the service.
- **Exports are versioned.** `ExportCodec` writes schema version 4 and reads versions 1 to 4; a file
  from a newer version is refused.
- **Notes keep pictures apart.** A drawing is stored inside its note. A picture is kept in
  `NoteImageStore`, and the note holds only its key.
- **Insights and reports are pure Dart.** `domain/insights` and `domain/reports` hold the scores,
  records and written text; `features/insights` and `features/reports` only show them.
- **Layouts are kept by name.** `SectionLayout` stores the order and hidden sections of Today and
  Analytics; a name it does not know is passed over.
- **Geometry runs left to right in both languages**; only text follows the reading direction
  (`GeometryLtr`, `ReadingDirection`).
- **Motion** is driven by springs that can be turned round (`SpringController`) and asks `MotionPolicy`.
  Taps go through `Pressable`, which plays a feedback token.
- **Glass** is for floating chrome and the lens of the wheels. One shape and one light model feed three
  tiers: refractive (shader), frosted, solid. Under the automatic choice a governor may lower the tier.
- **Reminders** follow the data: `ReminderScheduler` hands the nearest ones to the device after every
  change. Nothing else schedules notifications, and the web has none.
- **Pages** are pushed with `pushPage`; the main screens sit side by side in `ShellPager`, whose
  live position also drives the bottom bar.

## Decisions

`docs/decisions.md` holds the owner's decisions and wins over every other document.
