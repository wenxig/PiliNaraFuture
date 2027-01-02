// A fresh process per measurement, with one installation for every workload.
// This entry point is not imported by the application.
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../full_danmaku_benchmark.dart' as video;
import 'model_verification.dart' as models;
import 'phone_scenario.dart';

Future<void> main() async {
  try {
    if (!kProfileMode || !Platform.isAndroid) {
      throw UnsupportedError('Expected an Android profile');
    }
    final selected = await PhoneScenario.consume(Directory.systemTemp);
    if (selected == PhoneScenario.verify) return await models.main();
    return await video.runVideo(schedule: selected.video!);
  } catch (error) {
    debugPrintSynchronously('PNF_FAILURE ${error.runtimeType}');
    await stdout.flush();
    exit(1);
  }
}
