# auto_fill

Trackers that count by themselves (owner decision 74): a tracker linked to the phone's screen time or to
the watch's sleep (`Tracker.autoFill`) gets one entry a day from it. Off until the user links a tracker.

- `auto_filler.dart`: `AutoFiller`, one for the app. It fills at start, on return and when a tracker is
  linked: today and the 28 days before, as far as the source reaches.
- `auto_fill_state.dart`: how a source stands on this device, and the next step.
- `auto_fill_notices.dart`: the offer on Today and on a tracker's page, and what keeps a link from working.
- The switch itself is in the tracker editor (`trackers/editor/details/auto_fill_section.dart`).

## Rules

They are kept in `EntryService.fill`.

- The entry of a day has the same id on every device (`filledEntryId`), and a mark (`Entry.filled`).
  Changing its value takes the mark off: the entry is the user's from then on. A rating added to it does not.
- What the user logged, a skipped day and a deleted entry are left alone. When the user logs a day that had
  filled itself, the automatic entry goes.
- A day without data gets nothing, not zero.
- Screen time of a day never goes down, so of two phones the one used more counts.
- A sleep belongs to the day it began on. A length of time takes all the sleep of the day; a time range
  takes the longest sleep, with gaps of up to two hours joined and not counted.
- On a day that a linked tracker was scored, the daily screen time limit does not count in the overall
  adherence: the same time would count twice (`screenScorer`).
- The link is synced with the tracker; reading is switched on for each device.

## Privacy

Filled values are ordinary entries: stored, exported and synced. The screens say so where a tracker is
linked. Heart rate and the apps behind the screen time never become entries.
