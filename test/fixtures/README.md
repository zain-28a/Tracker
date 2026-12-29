# test/fixtures

- `version1.json`, `version1.db`: an export and a database file written by the app as it was at the end
  of stage 1 (commit 38af57c), before there were tasks, appointments or notes. They must open for ever:
  do not write them anew.
- `version2.json`, `version2.db`: the same from the end of stage 2 (commit f14af9e), with two notes that
  hold every kind of block there was. There were no pictures yet, and no ink over text.
- `version3.json`, `version3.db`: the same from the released 1.1.0 (commit 43c1b4a), with several live
  timers, a week review and a kept report. An unreleased build of the notes also wrote files of version 3,
  with pictures and ink over text but one live timer; `version3_test.dart` builds such a file.
- `orientation_1.jpg` to `orientation_8.jpg`: one picture, red at its top left and white along its foot,
  stored in each of the eight ways Exif knows.
- `photo.jpg`: 40 by 24 pixels, lying on its side by its Exif notes, which also name a place and a maker.
