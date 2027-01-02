// A fresh process per measurement, with one installation for every workload.
// This entry point is not imported by the application.
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../full_danmaku_benchmark.dart' show runVideo;
import 'model_verification.dart' as models;
import 'phone_player.dart';
import 'phone_scenario.dart';
import 'scroll.dart' as scroll;

Future<void> main() async {
  try {
    if (!kProfileMode || !Platform.isAndroid) {
      throw UnsupportedError('Expected an Android profile');
    }
    final selected = await PhoneScenario.consume(Directory.systemTemp);
    await switch (selected) {
      PhoneScenario.verify => models.main(),
      PhoneScenario.scrub => runScrubProfile(),
      PhoneScenario.scroll => scroll.main(),
      PhoneScenario.cold ||
      PhoneScenario.early ||
      PhoneScenario.cycle ||
      PhoneScenario.soak => runVideo(schedule: selected.video!),
    };
  } catch (error) {
    debugPrintSynchronously('PNF_FAILURE ${error.runtimeType}');
    await stdout.flush();
    exit(1);
  }
}
