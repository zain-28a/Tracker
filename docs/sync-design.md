# Sync between devices

The app stays local-first: it reads and writes its own database and never waits for the network. Sync
brings that database and the user's account to the same state, whenever it can.

| Part | Where |
| --- | --- |
| Versions, and the kinds of records that sync | `lib/domain/sync` |
| Noting every change | `ChangeLog`, `lib/data/sync/change_log.dart` |
| Taking changes in, conflicts | `SyncRecords`, `SyncSettling` |
| Pull, settle, push, pictures | `SyncEngine` |
| What a cloud service must offer | `RemoteStore`, `lib/data/sync/remote_store.dart` |

## Noting changes

`ChangeLog` listens to the stores inside the transaction that writes, so nothing that writes can forget
it. It keeps a version for each record in a store of its own, `syncRecords`. The records do not change
shape: databases and exports of every version open as before, and an export knows nothing of the sync.
Records from before the log are noted at the first sync.

A version is the instant of the change in milliseconds, a counter and the name of the device. It always
comes after the version the change was made on. A record waits to be sent while its version differs from
the one the account was last seen to have (its *base*). What is removed for good leaves its version.

## The rule

1. **A record that changed on one side only is taken over.** Clocks play no part in it.
2. **A record that changed on both sides apart: the later version wins, as a whole.** A deletion and a
   restore are changes like any other. The losing copy is kept for 30 days on the device that settled the
   conflict (`SyncRecords.losingCopies`; no screen shows it yet).
3. **Clearing out never beats a change.** Removal after 30 days in "recently deleted" is no change. When
   a tracker, task or appointment was brought back elsewhere, so is all that belonged to it.
4. **Live timers.** One per tracker or task, so a timer started here can be finished there. The entry
   takes over the timer's id: finished on both devices, it counts once, and a finished timer does not come
   back. Of two started apart for the same thing, the one started first goes on.
5. **Once a day.** Logged on two devices apart, the side with the latest change keeps the day and the
   other goes to "recently deleted", as in an import.
6. **Repeating tasks.** Closed on two devices apart, the untouched extra occurrence goes.

Rules 4 to 6 are settled by the device that comes second, and sent as ordinary changes.

**Scores.** An entry carries the rules it was logged under, and they travel with it. Nothing is rescored.
When two devices change the goal of a tracker apart, the losing goal also leaves the tracker's history;
what was logged under it keeps it.

**Clocks.** A clock that runs behind can only lose true conflicts. Changes from a clock that runs more
than two minutes ahead of the service count as made at the time of the sync.

**First sign-in.** Records with the same id follow the rule, by the date in the record, so an old backup
restored on a new device does not undo later changes. All others are added. The account's settings hold.
Data that was synced with one account is never sent to another without asking
(`SyncOtherAccountException`, `forgetAccount`).

**Interruption.** Every local step is one transaction, the cursor included. A push names the base it was
made on, so another device is never overwritten unseen, and sending twice does no harm. A sync that failed
is run again.

**Import** writes ordinary changes, dated by the records. A restored backup brings back, on all devices,
what was cleared out since.

## What syncs

Trackers, categories, entries, tasks, lists, sessions, appointments and their exceptions, notes with their
drawings and pictures, folders, week reviews, live timers, and the hour a day starts at.

What stays on the device: all other settings (language, glass, motion, haptics, layouts, recent icons,
what was celebrated), written reports, which are made from the records, cached drawings, reminders as
scheduled (each device reminds), and losing copies.

A new kind of record is one line in `SyncKind`. A change of shape that older versions cannot read needs a
higher `ExportCodec.schemaVersion`; older apps then stop syncing and ask for an update.

## When it syncs

`CloudAccount` syncs when the app starts or comes back, five seconds after a change, every five minutes
while it is open, and when it is left with something unsent. There is no sync while the app is closed. A
note that is open in the editor while a newer copy arrives is saved over it with the next letter typed;
the arrived copy is then not kept as a losing one.

## What the adapter must guarantee

- Accept a pushed record only if it is absent, still at `base`, or already at the version sent. Return
  the others as they are. Versions are compared for equality only.
- Give each accepted change a place in one order per account. A place must never become visible before
  a lower one does, or a device would pass it by. Keep the order within a push.
- Keep removed records as rows without a body, for ever.
- Return its own time with each page.
- Keep pictures by id. The bytes of an id never change. A push and its pictures are separate, so pictures
  that no note names can stay behind; a clean-up may only remove old ones.
- Let each account reach its own rows and pictures only.

On Supabase (`SupabaseRemoteStore`) this is `supabase/schema.sql`: one table and two functions, with
row-level security, limits for each account, and a private bucket with a folder for each account. The bodies are text, because
PostgreSQL's own JSON refuses characters that a note may hold.

## Deleting the account

The app asks for the password and signs in anew, unties the records here from the account
(`forgetAccount`), deletes the pictures, and then calls `delete_account`. Stopped at any point, the account
is still there and the next sync sends again what it lost. The records on every device stay.

## Open questions for the owner

1. **Losing copies.** Should the app show them, for instance under "recently deleted"? They are kept for
   now, and nobody sees them.
2. **Settings.** Only the hour a day starts at is shared. Should the order of Today and Analytics or the
   language be shared too?
3. **Two timers started apart for one tracker.** The first goes on and the time of the second is dropped if
   it was not covered. Is that right?
4. **Encryption** of the records before they leave the device, and what a forgotten password would then
   cost: see `docs/security.md`.
