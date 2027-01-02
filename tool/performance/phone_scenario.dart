import 'dart:io';

import 'video_workload.dart';

/// A one-shot choice in the private cache of a dedicated benchmark APK.
/// Only known enum names are accepted. No parameters, paths or media URLs.
enum PhoneScenario {
  cold((rounds: 1, leadMs: 0, settleEvery: 0)),
  early((rounds: 1, leadMs: 3500, settleEvery: 0)),
  cycle((rounds: 5, leadMs: 3500, settleEvery: 5)),
  soak((rounds: 30, leadMs: 3500, settleEvery: 5)),
  scrub(null),
  scroll(null),
  verify(null);

  const PhoneScenario(this.video);
  final VideoSchedule? video;
  static const selection = 'pnf-scenario';

  static Future<PhoneScenario> consume(Directory cache) async {
    final path = File.fromUri(cache.uri.resolve(selection));
    if (FileSystemEntity.typeSync(path.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await path.length() > 32) {
      throw const FormatException('Expected a short benchmark selection');
    }
    final value = (await path.readAsString()).trim();
    final selected = values.byName(value);
    // Never replay a previous task on a second launch.
    await path.delete();
    return selected;
  }
}
