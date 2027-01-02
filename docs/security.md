# Security and privacy

What the app holds: notes with pictures and drawings, tasks, habits, appointments; an email address and a
session when there is an account. Sleep and heart rate are read from Health Connect to be shown, and are
not stored, exported or sent. Screen time (Android, off until switched on) is read from the usage
history: which app was used for how long is held in memory to be shown, and is never stored, exported,
synced or logged. Only the total of each day, with the limit in force then, is kept, in a database of its
own that stays on the device: not exported, not synced, and left out of Android's backup and transfer.
The limit itself is a setting, and is exported with the others. The app sees only the names of apps that
have an icon and of launchers (no `QUERY_ALL_PACKAGES`).

The exception is a tracker that the user links to the phone or the watch (owner decision 74). The screen time
of a day, or the sleep that began on it with its times, then becomes an ordinary entry of that tracker:
stored, exported, synced with the account when there is one, and in Android's backup. The screen says so where
the link is made. It is off for every tracker until then, except that the two examples "sleep" and "phone time"
come with it switched on in the form, with the same sentence, before anything is saved. Heart rate and the names
of apps never become entries. Switching the link off keeps the entries there are; they can be deleted.

When a reading fails, the screen shows the code and the class of the error, never its message, which could hold
data. Nothing of it is sent.

Measured against OWASP MASVS (storage, authentication, network, platform, code, privacy), the guidance of
Supabase on row-level security and the Data API, and Android's on backups.

## Threats, and what protects

| Threat | Protection |
| --- | --- |
| Another account, or anyone with the public key, reads the cloud | Row-level security on the records and the pictures; anonymous users have no rights at all. Checked by `supabase/test` |
| An account fills or floods the project | Limits for each account in `schema.sql`: 200,000 records, 100 MB, 16 MB a record, 5000 pictures, 500 MB of pictures. Attempts to sign in are limited by Supabase |
| A stolen token deletes the account | Deleting needs a sign-in with the password within 10 minutes, checked by the database |
| Listening on the network | HTTPS only; no request follows a redirect; no token or record in an error or the device's log |
| A weak password | At least 10 characters, and not one of those guessed first (`PasswordRule`) |
| Another app on the phone | Files in the app's own folder; the session under a key of the Android Keystore; only the main screen can be opened from outside, and it takes no links |
| Google's backup | Only where it is encrypted with the screen lock. Never the session, and not the pictures in notes |
| Someone looking at the locked phone | For who hides sensitive notifications in Android's settings, timers and reminders show no names there |
| Copies left behind | What the picture and file pickers copy is deleted when the app next starts; the place is taken out of photos |
| A false update of the APK | Builds are signed with the owner's key. The public test key is used only when asked for, and the release says so with the SHA-256 of the file |
| A bad package in the build | Actions pinned by commit, packages by the hashes in `pubspec.lock`; the job that builds cannot write to the repository, and the key is there only while the APK is built |

## What it does not protect against

- **Whoever runs the Supabase project, and Supabase itself, can read the records and pictures.** They are
  encrypted on the way and on the disk of the service, not from it.
- **An unlocked phone.** The app has no lock of its own, and shows in the list of recent apps.
- **A phone that is rooted or infected.** The database is not encrypted beyond what Android does for all
  files. A key kept on the same phone would add little, and losing it would lose the data.
- **An exported file** is plain text, wherever it is put.
- **Signing out leaves the records on the phone**; clearing the data of the app in Android removes them.
- After signing out elsewhere, a token in use stays good until it runs out, an hour at most.
- Deleting an account does not reach into backups that Supabase keeps, for as long as it keeps them.
- Certificates are not pinned: Supabase changes its own, and an app with an old pin could not connect.
- The web version is not released. Before it is, it needs a content security policy: a browser keeps the
  session where a script on the page could read it.

## Owner choices

1. **End-to-end encryption.** Nobody but the user could read the cloud copy. A forgotten password, with the
   recovery key lost too, loses that copy for good, and the server could no longer be searched for a fault.
   Recommended: not in 1.3; later as an option with a recovery key to write down, above all if friends use
   the app and should not have to trust the owner. Not built.
2. **App lock** with fingerprint or the screen lock, off by default, and with it hiding the app among the
   recent apps. Recommended as the next step. Not built.
3. **Sign-ups.** Recommended: closed in Supabase once the accounts exist.
4. **Removing the records from the phone when signing out**, as a question. Not built.

A release in a store also needs a privacy policy, shown when Health Connect asks why the app reads health
data, and a web page to ask for the deletion of an account.
