import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';

import '../../tool/performance/launch_metrics.dart';

PerformanceReport _trace({
  bool duplicate = false,
  bool orphan = false,
  bool skipStorage = false,
  bool submit = true,
  Outcome status = Outcome.success,
}) {
  var clock = 0;
  final data = Recording(nowUs: () => clock);
  final startup = data.begin(.startup, .startup)!;
  clock += 12;
  for (final op in <Operation>[
    .startupStrings,
    .startupMedia,
    .startupDirectory,
    if (!skipStorage) .storage,
    .startupNetwork,
    .startupResources,
    .startupPlatform,
    .startupAccounts,
    .startupRoutes,
  ]) {
    startup.run(() => data.begin(op, .startup)!.end());
  }
  if (duplicate) startup.run(() => data.begin(.storage, .startup)!.end());
  final mount = orphan
      ? data.begin(.startupMount, .startup)!
      : startup.run(() => data.begin(.startupMount, .startup)!);
  clock += 37;
  if (submit) {
    data.submitted(412343212335, .member, 90);
    clock++;
    data
      ..submitted(42, .video, 60)
      ..rendered(42, 95, 901, 2200)
      ..rendered(412343212335, 24000, 5000, 35000);
  }
  mount.end(status);
  startup.end();
  data.begin(.api, .comments)!.end(.failed);
  data.begin(.navigation, .downloads)!.end();
  return data.report();
}

void main() {
  test('launch output only includes named launch durations and numeric frame timings', () {
    final trace = _trace();
    final metrics = launchMetrics(trace, attachedUs: 12, rasterSignalUs: 57);
    final stages = metrics['stagesUs']! as Map<String, int>;
    expect(stages['startup'], 50);
    expect(stages['storage'], 0);
    expect(stages['startupMount'], 38);
    expect(stages, hasLength(11));
    expect(metrics['firstMeasured'], {
      'uiUs': 24000,
      'rasterUs': 5000,
      'totalUs': 35000,
      'hz': 90,
    });
    expect(
      jsonEncode(metrics),
      isNot(
        matches(
          RegExp(
            'member|412343212335|downloads|api|navigation|failed|comments',
          ),
        ),
      ),
    );
    expect(
      launchMetrics(_trace(submit: false), attachedUs: 12, rasterSignalUs: 57),
      isNot(contains('firstMeasured')),
    );
  });

  test('incomplete or unrelated samples cannot be taken as launch timings', () {
    for (final trace in [
      _trace(orphan: true),
      _trace(skipStorage: true),
      _trace(duplicate: true),
      _trace(status: .incomplete),
      _trace(status: .cancelled),
      _trace(status: .failed),
      Recording().report(),
    ]) {
      expect(
        () => launchMetrics(trace, attachedUs: 12, rasterSignalUs: 57),
        throwsStateError,
      );
    }
    expect(
      () => launchMetrics(_trace(), attachedUs: 20, rasterSignalUs: 5),
      throwsStateError,
    );
  });
}
