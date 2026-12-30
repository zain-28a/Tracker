// Random work on two devices with wrong clocks and a bad connection: whatever
// happened, both and the account end up the same. The seed is in the name of a
// failing test.

import 'dart:math';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_remote_store.dart';
import 'sync_harness.dart';

Future<void> _act(Device device, Random random) async {
  final services = device.data.services;
  final repositories = device.data.repositories;
  T? pick<T>(List<T> of) => of.isEmpty ? null : of[random.nextInt(of.length)];
  final tracker = pick(await repositories.trackers.all());
  final entry = pick(await repositories.entries.all());
  final task = pick(await repositories.tasks.tasks.all());
  final note = pick(await repositories.notes.all());
  switch (random.nextInt(22)) {
    case 0:
      await device.data.addTracker(
        id: 't${random.nextInt(4)}',
        entryMode: EntryMode.values[random.nextInt(2)],
      );
    case 1 || 2 || 3 when tracker != null:
      await device.data.logHours(random.nextInt(9) + 1, id: tracker.id);
    case 4 when entry != null:
      await services.entryService.delete(entry.id);
    case 5:
      final deleted = pick(await repositories.entries.watchDeleted().first);
      if (deleted != null) await services.entryService.restore(deleted.id);
    case 6 when tracker != null:
      await services.trackerService.delete(tracker.id);
    case 7:
      final deleted = pick(await repositories.trackers.watchDeleted().first);
      if (deleted != null) await services.trackerService.restore(deleted.id);
    case 8 when tracker != null:
      await services.trackerService.reorder(<String>[tracker.id]);
    case 9 || 10 when tracker != null && !tracker.isArchived:
      await services.timerService.start(tracker.id);
    case 11 || 12:
      final timer = pick(await repositories.timers.all());
      if (timer == null) return;
      await (random.nextBool() ? services.timerService.finish : services.timerService.pause)(
        timer.trackerId,
      );
    case 13:
      await services.tasks.tasks.save(
        services.tasks.tasks
            .draft(title: 'Task')
            .copyWith(
              workDate: TaskDate(services.today),
              recurrence: random.nextBool() ? const Recurrence(unit: RecurrenceUnit.day) : null,
              trackerId: tracker?.id,
            ),
      );
    case 14 || 15 when task != null:
      await services.tasks.tasks.complete(<String>[task.id]);
    case 16 when task != null && task.isOpen:
      await services.tasks.timers.start(task.id);
    case 17:
      final timer = pick(await repositories.tasks.timers.all());
      if (timer != null) await services.tasks.timers.finish(timer.taskId);
    case 18:
      await services.notes.save(services.notes.draft().copyWith(title: 'n${random.nextInt(99)}'));
    case 19 when note != null:
      await services.notes.save(note.copyWith(title: 'n${random.nextInt(99)}'));
    case 20 when note != null:
      await services.notes.delete(<String>[note.id]);
    case 21:
      await services.purgeExpired();
  }
}

void main() {
  for (var seed = 0; seed < 60; seed++) {
    test('random work, seed $seed', () async {
      final random = Random(seed);
      final pair = await Pair.open();
      final devices = <Device>[pair.a, pair.b];
      for (var step = 0; step < 120; step++) {
        final device = devices[random.nextInt(2)];
        final passes = Duration(
          minutes: random.nextInt(40) == 0 ? 60 * 24 * 25 : random.nextInt(90),
        );
        for (final clock in <FixedClock>[
          pair.a.data.clock,
          pair.b.data.clock,
          pair.account.clock,
        ]) {
          clock.advance(passes);
        }
        // One of the clocks is wrong now and then.
        if (random.nextInt(50) == 0) {
          device.data.clock.advance(Duration(hours: random.nextInt(200) - 100));
        }
        if (random.nextInt(6) != 0) {
          await _act(device, random);
          continue;
        }
        device.remote.failure = (_, _) =>
            random.nextInt(4) == 0 ? Failure.values[random.nextInt(2)] : null;
        try {
          await device.sync();
        } on ConnectionLost {
          // It is run again some time.
        }
        device.remote.failure = null;
      }
      await pair.settle();
    });
  }
}
