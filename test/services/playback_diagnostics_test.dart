import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/services/playback_diagnostics.dart';

void main() {
  test('every notice can be recovered from the original local format and translated', () async {
    final writes = <List<String>>[];
    final log = PlaybackDiagnostics(
      saved: null,
      store: (rows) async {
        writes.add(rows);
      },
    );
    addTearDown(log.dispose);
    for (final kind in PlaybackNotice.values) {
      log.record(
        kind,
        video: VideoType.pgc,
        cdn: CDNService.ali,
        network: DioExceptionType.receiveTimeout,
        area: 'tw',
        code: -101,
        index: 1,
        count: 3,
        ms: 258,
      );
    }
    await Future<void>.microtask(() {});
    expect(writes, hasLength(1));
    expect(log.value.map((e) => e.notice), PlaybackNotice.values);
    for (final entry in log.value) {
      final restored = PlaybackLine.fromStorage(entry.storage);
      expect(restored.notice, entry.notice, reason: entry.storage);
      expect(restored.text, entry.text);
      expect(restored.text, isNot(contains('playback.log.')));
      expect(restored.text, isNot(contains('{0}')));
    }
  });

  test('typed fields and old free text cannot place URLs, cookies or arbitrary regions into copies', () async {
    const prefix = '2026-03-16T19:23:02.012  ';
    const bogus = 'synthetic_private_value';
    final saves = <List<String>>[];
    final log = PlaybackDiagnostics(
      saved: [
        '$prefix请求播放地址 · ugc',
        '$prefix漫游解析成功 · tw · 27 ms',
        '$prefix打开媒体 · ugc · CDN 策略 自定义 · 备用 2 条',
        '$prefix播放器错误 · https://host.invalid/$bogus',
        '$prefix解析 HTTP 错误 · $bogus',
        '$prefix漫游解析成功 · $bogus · 27 ms',
        '$prefix开始缓冲\n$bogus',
        '$prefix请求播放地址 · $bogus',
        '$prefix打开媒体 · ugc · CDN 策略 $bogus · 备用 1 条',
        '$bogus  开始缓冲',
        '$prefix${'x' * 5000}',
      ],
      store: (rows) async {
        saves.add(rows);
      },
    );
    addTearDown(log.dispose);
    expect(log.value.take(3).map((e) => e.notice), [
      PlaybackNotice.request,
      PlaybackNotice.roamingReady,
      PlaybackNotice.open,
    ]);
    expect(
      log.value.skip(3).every((e) => e.notice == PlaybackNotice.redacted),
      isTrue,
    );
    expect(saves, isEmpty);
    log
      ..record(.roamingWeb, area: bogus)
      ..record(.open, video: VideoType.ugc, count: 1);
    expect(log.value.last.text, contains('自定义'));
    await Future<void>.microtask(() {});
    expect(log.value.map((e) => e.text).join(), isNot(contains(bogus)));
    expect(saves.single.join(), isNot(contains(bogus)));
    expect(saves.single.join(), contains('other'));
  });

  test('a burst retains 200 immutable entries in order and clearing prevents queued resurrection', () async {
    final saves = <List<String>>[];
    final log = PlaybackDiagnostics(
      saved: null,
      store: (rows) async {
        saves.add(rows);
      },
    );
    addTearDown(log.dispose);
    for (var i = 0; i < 600; i++) {
      log.record(.buffered, ms: i);
    }
    final before = log.value;
    expect(before, hasLength(200));
    expect(log.value, same(before));
    expect(before.first.text, endsWith('400 ms'));
    expect(before.last.text, endsWith('599 ms'));
    expect(before.clear, throwsUnsupportedError);
    await Future<void>.microtask(() {});
    expect(saves.single, hasLength(200));
    log.record(.openFailed);
    await log.clear();
    await Future<void>.microtask(() {});
    expect(saves, hasLength(2));
    expect(saves.last, isEmpty);
    expect(log.value, isEmpty);
    expect(before.last.text, endsWith('599 ms'));
  });

  test(
    'a failed clear keeps lines written while the request was pending',
    () async {
      final clearing = Completer<void>();
      final log = PlaybackDiagnostics(
        saved: null,
        store: (rows) => rows.isEmpty ? clearing.future : Future<void>.value(),
      );
      addTearDown(log.dispose);
      log.record(.play);
      final waiting = expectLater(log.clear(), throwsStateError);
      log.record(.retry);
      clearing.completeError(StateError('disk'));
      await waiting;
      expect(log.value.map((e) => e.notice), [
        PlaybackNotice.play,
        PlaybackNotice.retry,
      ]);
    },
  );
}
