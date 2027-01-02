// Runtime-only controls for the local video profile. Never imported by the app.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'video_corpus.dart';
import 'video_log.dart';

typedef VideoSchedule = ({int rounds, int leadMs, int settleEvery});

/// The default desktop case is a single cold run. A list of names repeats
/// in one process so leaks across media/texture ownership changes are visible.
final class VideoWorkload {
  VideoWorkload._(
    this.directory,
    this._temporary,
    this.samples,
    this.rounds,
    this.renderer,
    this.leadMs,
    this.pauseMs,
    this.settleEvery,
  );
  final Directory directory;
  final bool _temporary;
  final List<String> samples;
  final int rounds;
  final String renderer;
  final int leadMs, pauseMs, settleEvery;
  bool get suite => rounds > 1 || samples.length > 1;
  late final List<File> segments;
  static const _mobileSamples = 'real-1000,real-2500,unique-5000,real-5000';
  static final _samplePattern = RegExp(r'^(real|repeat|unique)-[1-9]\d{3,4}$');

  static Future<VideoWorkload> open({VideoSchedule? schedule}) async {
    if (!const bool.fromEnvironment('DM_BENCHMARK')) {
      throw StateError('Missing DM_BENCHMARK=true');
    }
    if (!kProfileMode) {
      throw StateError('Use a profile build for measurements.');
    }
    final env = Platform.environment;
    final path = env['DM_BENCH_DIR'];
    final embedded = path == null && (Platform.isAndroid || Platform.isIOS);
    const cases = String.fromEnvironment(
      'DM_SAMPLE',
      defaultValue: _mobileSamples,
    );
    final samples = (env['DM_SAMPLE'] ?? (embedded ? cases : 'real-1000'))
        .split(',');
    final renderer = env['DM_RENDERER'] ?? (embedded ? 'atlas' : 'full');
    int param(String name, int fallback) =>
        env.containsKey(name) ? int.parse(env[name]!) : fallback;
    final rounds =
        schedule?.rounds ??
        param(
          'DM_ROUNDS',
          const int.fromEnvironment('DM_ROUNDS', defaultValue: 1),
        );
    final lead =
        schedule?.leadMs ??
        param('DM_LEAD_MS', const int.fromEnvironment('DM_LEAD_MS'));
    final pause = param(
      'DM_PAUSE_MS',
      const int.fromEnvironment('DM_PAUSE_MS', defaultValue: 250),
    );
    final settleEvery =
        schedule?.settleEvery ??
        param(
          'DM_SETTLE_PASSES',
          const int.fromEnvironment('DM_SETTLE_PASSES'),
        );
    if (rounds < 1 ||
        rounds > 250 ||
        samples.any((s) => !_samplePattern.hasMatch(s)) ||
        lead < 0 ||
        lead > 10000 ||
        pause < 0 ||
        pause > 10000 ||
        settleEvery < 0 ||
        settleEvery > rounds ||
        !const {'baseline', 'full', 'atlas'}.contains(renderer)) {
      throw ArgumentError('Invalid video benchmark settings');
    }
    if (path == null && !embedded) throw ArgumentError('Missing DM_BENCH_DIR');
    final dir = embedded
        ? await Directory.systemTemp.createTemp('pili-profile-')
        : Directory(path!);
    final run = VideoWorkload._(
      dir,
      embedded,
      samples,
      rounds,
      renderer,
      lead,
      pause,
      settleEvery,
    );
    try {
      if (embedded) await run._stage();
      run.segments = videoInputs(dir)
          .where((file) => file.path.endsWith('.pb'))
          .toList();
      return run;
    } catch (_) {
      await run.close();
      rethrow;
    }
  }

  /// Only generated test projects contain this asset directory. All file I/O
  /// for copying the offline corpus is finished before recording starts.
  Future<void> _stage() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final input =
        manifest
            .listAssets()
            .where(
              (name) =>
                  name.startsWith(corpusAssets) &&
                  isVideoInput(name.substring(corpusAssets.length)),
            )
            .toList()
          ..sort();
    if (input.length < 2) throw StateError('No video profile assets');
    for (final name in input) {
      final data = await rootBundle.load(name);
      await File('${directory.path}/${name.substring(corpusAssets.length)}')
          .writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
    }
  }

  Future<void> save(
    int index,
    String sample,
    Map<String, Object?> result,
  ) async {
    final contents = jsonEncode(result);
    if (_temporary) {
      // Preserve the sanitized, per-frame trace despite logcat's line limit.
      // No source IDs, subtitles, filenames, account data or media are emitted.
      for (final line in videoTraceLines(index, contents)) {
        debugPrintSynchronously(line);
      }
    } else {
      final suffix = suite ? '-${index.toString().padLeft(4, '0')}' : '';
      final output = File('${directory.path}/$renderer-$sample$suffix.json');
      await output.create(exclusive: true);
      await output.writeAsString(contents);
    }
  }

  Future<void> close() async {
    if (_temporary) await directory.delete(recursive: true);
  }
}
