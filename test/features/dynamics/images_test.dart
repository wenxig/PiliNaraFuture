import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/data/images.dart';
import 'package:pilinarafuture/models/dynamics/result.dart'
    show FilePicModel, OpusPicModel;
import 'package:pilinarafuture/models_new/upload_bfs/data.dart';
import 'package:pilinarafuture/observability/performance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pictures = [
    FilePicModel(path: 'personal/photo'),
    OpusPicModel(url: 'saved/url', width: 200, height: 100),
    FilePicModel(path: 'personal/photo-2'),
  ];
  Success<UploadBfsResData> uploaded(String name) => Success(
    UploadBfsResData.fromJson({
      'image_url': name,
      'image_width': 400,
      'image_height': 300,
      'img_size': 10,
    }),
  );

  test(
    'out-of-order responses keep the draft order and reuse existing pictures',
    () async {
      final first = Completer<LoadingState<UploadBfsResData>>();
      final sent = <String>[];
      final batch = PublicationImages(
        upload: (path, token) async {
          sent.add(path);
          return sent.length == 1 ? first.future : uploaded('second');
        },
      );
      final result = batch.prepare(pictures);
      expect(sent, ['personal/photo', 'personal/photo-2']);
      first.complete(uploaded('first'));
      final rows = (await result).data;
      expect(rows.map((e) => e['img_src']), ['first', 'saved/url', 'second']);
      expect(rows[1]['img_height'], 100);
      expect(rows.last['img_width'], 400);
    },
  );

  test(
    'first failure cancels siblings and reports only an operation outcome',
    () async {
      appPerformance.start();
      final pending = Completer<LoadingState<UploadBfsResData>>();
      late CancelToken request;
      final batch = PublicationImages(
        upload: (path, token) async {
          request = token;
          return path.endsWith('2')
              ? const Failure('private server detail')
              : pending.future;
        },
      );
      final result = await batch.prepare(pictures);
      expect(result, const Failure('private server detail'));
      expect(request.isCancelled, isTrue);
      pending.complete(uploaded('too-late'));
      await appPerformance.stop();
      final report = appPerformance.report!;
      expect(report.spans.single.operation, Operation.imageUpload);
      expect(report.spans.single.outcome, Outcome.failed);
      final text = jsonEncode(report);
      for (final value in ['personal/', 'private server detail', 'saved/url']) {
        expect(text, isNot(contains(value)));
      }
    },
  );

  test('a cancelled form cannot publish even when a transport ignores cancellation', () async {
    final pending = Completer<LoadingState<UploadBfsResData>>();
    final batch = PublicationImages(upload: (_, _) => pending.future);
    final result = batch.prepare(pictures);
    batch
      ..cancel()
      ..cancel();
    pending.complete(uploaded('too-late'));
    expect(await result, const Failure(null, kind: FailureKind.cancelled));
  });

  test('no publishable result on a missing file or malformed upload', () async {
    final broken = PublicationImages(
      upload: (_, _) async => throw StateError('path'),
    );
    expect(
      (await broken.prepare(pictures) as Failure).kind,
      FailureKind.unavailable,
    );
    final empty = PublicationImages(upload: (_, _) async => uploaded(''));
    expect(
      (await empty.prepare(pictures) as Failure).kind,
      FailureKind.malformed,
    );
  });
}
