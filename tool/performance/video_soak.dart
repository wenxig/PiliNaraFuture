// Reads one process in execution order. Multiple cold launches must never
// masquerade as repeated disposal and construction in the same process.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pilinarafuture/observability/report.dart';

import 'video_corpus.dart';
import 'video_summary.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected pass count and one ordered video trace');
  }
  final rows = readSoak(args.last);
  stdout.writeln(
    jsonEncode(summarizeSoak(rows, passes: int.parse(args.first))),
  );
}

/// Desktop clips are separate files. Sort by the runner's sequence number,
/// since sorting by filename would group samples across different passes.
List<VideoRow> readSoak(String input) {
  final dir = Directory(input);
  if (!dir.existsSync()) return readVideoSet(input);
  final files = <int, File>{};
  final suffix = RegExp(r'-(\d{4,})\.json$');
  for (final entity in dir.listSync(followLinks: false).whereType<File>()) {
    final match = suffix.firstMatch(entity.uri.pathSegments.last);
    if (match == null) continue;
    final index = int.parse(match[1]!);
    if (files.containsKey(index)) {
      throw const FormatException('Duplicate video number');
    }
    files[index] = entity;
  }
  final rows = <VideoRow>[];
  for (var i = 1; i <= files.length; i++) {
    final file = files[i];
    if (file == null) throw const FormatException('Missing video number');
    final clip = readVideoSet(file.path);
    if (clip.length != 1) throw const FormatException('Expected one clip');
    rows.add(clip.single);
  }
  return rows;
}

/// The runner alternates direction each pass. Compare equal blocks of whole
/// passes so the proportion of each workload stays constant.
VideoRow summarizeSoak(
  List<VideoRow> rows, {
  required int passes,
  int blockSize = 5,
}) {
  if (passes < 2 ||
      blockSize <= 0 ||
      rows.isEmpty ||
      rows.length % passes != 0) {
    throw const FormatException('Expected complete video passes');
  }
  final width = rows.length ~/ passes;
  final names = rows.take(width).map((r) => r['sample'] as String).toList();
  if (names.toSet().length != names.length) {
    throw const FormatException('Duplicate video within first pass');
  }
  final checkpoints = <VideoRow>[];
  final every = rows.first['settleEvery'] ?? 0;
  if (every is! int ||
      every < 0 ||
      every > passes ||
      (every == 0 && rows.first.containsKey('settleEvery')) ||
      rows.first['settleMs'] != (every > 0 ? videoSettleMs : null)) {
    throw const FormatException('Invalid idle sampling interval');
  }
  for (final (i, row) in rows.indexed) {
    final pass = i ~/ width;
    final column = i % width;
    final expected = names[pass.isEven ? column : width - 1 - column];
    final idle =
        column == width - 1 &&
        settleAfterPass(pass + 1, every: every, total: passes);
    if (idle != row.containsKey('settledRss') ||
        idle &&
            (row['settledRss'] is! int || (row['settledRss'] as int) <= 0)) {
      throw const FormatException('Missing or unexpected idle RSS');
    }
    if (idle) {
      checkpoints.add({
        'pass': pass + 1,
        'afterDisposeRss': row['afterDisposeRss'],
        'settledRss': row['settledRss'],
      });
    }
    if (row['pass'] != pass + 1 ||
        row['sample'] != expected ||
        (row['afterDisposeRss'] as int) <= 0 ||
        (row['startRss'] as int) <= 0) {
      throw const FormatException('Invalid playback order or RSS');
    }
  }

  // Reuse every timing and completeness check from the frame comparison.
  final summary = summarizeVideo(rows);
  final samples = summary['samples'] as VideoRow;
  final blocks = <VideoRow>[];
  for (var start = 0; start < passes; start += blockSize) {
    final end = math.min(start + blockSize, passes);
    final runs = <VideoRow>[
      for (final name in names)
        ...(samples[name]['perRun'] as List<VideoRow>).getRange(start, end),
    ];
    final rss = runs.map((r) => r['afterDisposeRss'] as int).toList();
    final phases = <String, (int, int)>{};
    for (final run in runs) {
      for (final peak in run['peaks'] as List<VideoRow>) {
        final phase = peak['phase'] as String;
        final (frames, over) = phases[phase] ?? (0, 0);
        phases[phase] = (
          frames + (peak['frames'] as int),
          over + (peak['over'] as int),
        );
      }
    }
    blocks.add({
      'fromPass': start + 1,
      'throughPass': end,
      'afterDisposeRss': {
        'min': rss.reduce(math.min),
        ...Distribution(rss).toJson(),
      },
      'firstPictureUs': Distribution(
        runs.map((r) => r['firstPictureUs'] as int),
      ).toJson(),
      'seekToPaintUs': Distribution(runs.map((r) => r['seekToPaintUs'] as int))
          .toJson(),
      'phases': {
        for (final MapEntry(:key, value: (frames, over)) in phases.entries)
          key: {'frames': frames, 'over': over},
      },
    });
  }
  return {
    'conditions': summary['conditions'],
    'order': names,
    'passes': passes,
    'clips': rows.length,
    'initialRss': rows.first['startRss'],
    'finalRss': rows.last['afterDisposeRss'],
    if (checkpoints.isNotEmpty) 'checkpoints': checkpoints,
    'blocks': blocks,
  };
}
