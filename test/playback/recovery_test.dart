import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/recovery.dart';

void main() {
  testWidgets('a burst of live errors keeps the first recovery deadline', (
    tester,
  ) async {
    final recovery = PlaybackRecovery();
    final actions = <String>[];
    recovery.schedule(.live, () => actions.add('room'));
    await tester.pump(const Duration(seconds: 2));
    recovery.schedule(.live, () => actions.add('duplicate'));
    await tester.pump(const Duration(seconds: 1));
    expect(actions, ['room']);
    await tester.pump(const Duration(seconds: 4));
    expect(actions, ['room']);
  });
  testWidgets('an available backup supersedes a slower same-source retry', (
    tester,
  ) async {
    final recovery = PlaybackRecovery();
    final actions = <String>[];
    recovery
      ..schedule(.retry, () => actions.add('same'))
      ..schedule(.backup, () => actions.add('backup'))
      ..schedule(.backup, () => actions.add('duplicate'));
    await tester.pump(const Duration(seconds: 1));
    expect(actions, ['backup']);
    await tester.pump(const Duration(seconds: 4));
    expect(actions, ['backup']);
  });
  testWidgets('source replacement cancels recovery and clears its cooldown', (
    tester,
  ) async {
    final recovery = PlaybackRecovery();
    final actions = <String>[];
    recovery
      ..schedule(.retry, () => actions.add('old'))
      ..reset()
      ..schedule(.retry, () => actions.add('new'));
    await tester.pump(const Duration(seconds: 3));
    recovery.schedule(.retry, () => actions.add('repeat'));
    await tester.pump(const Duration(seconds: 3));
    expect(actions, ['new']);
    recovery
      ..schedule(.backup, () => actions.add('stale'))
      ..reset();
    await tester.pump(const Duration(seconds: 2));
    expect(actions, ['new']);
  });
}
