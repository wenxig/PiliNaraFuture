import 'dart:convert';
import 'dart:io';

import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/prediction_queue.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';

import '../../test/support/review_models.dart';
import 'reviews.dart';

enum _Path { direct, worker, serial, page }

/// Use the same verified weights and inputs for all four paths. The queue
/// reports dispatch and wait separately. Neither field includes rule matching,
/// file verification or opening the model in a new worker.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'compare warm native calls, worker round trips and review queuing',
    () async {
      final text = await releaseFixture(ReviewStage.text);
      final name = await releaseFixture(ReviewStage.username);
      final files = {ReviewStage.text: text, ReviewStage.username: name};
      final body = LocalDetector(
        ModelKind.text,
        text.graph,
        sidecar: text.sidecar,
      );
      addTearDown(body.close);
      final author = LocalDetector(
        ModelKind.username,
        name.graph,
        sidecar: name.sidecar,
      );
      addTearDown(author.close);
      final worker = ReplyInferenceWorker();
      addTearDown(worker.close);
      final queue = PredictionQueue();
      addTearDown(queue.close);
      addTearDown(appPerformance.clear);
      final inputs = List.generate(80, reviewInput);

      Decisions native((String, String) row) => {
        'text': body.predict(row.$2, sender: row.$1),
        'username': author.predict(row.$1),
      };
      final reference = inputs.map(native).toList();
      for (final value in reference) {
        expect(value['username']?['label'], isA<String>());
        expect(value['text']?['score'], isA<num>());
      }

      Future<Decisions> evaluate((String, String) row) => worker.predict(
        models: files,
        text: row.$2,
        username: row.$1,
        sender: row.$1,
      );

      Future<void> run(_Path path, int pass) async {
        final results = <Decisions>[];
        final width = path == _Path.page ? 20 : 1;
        final queued = path == _Path.serial || path == _Path.page;
        appPerformance
          ..scene = Scene.comments
          ..start();
        final clock = Stopwatch()..start();
        try {
          if (path == _Path.direct) {
            for (final row in inputs) {
              results.add(
                appPerformance.measureSync(
                  Operation.commentSender,
                  () => native(row),
                ),
              );
            }
          } else if (!queued) {
            for (final row in inputs) {
              results.add(
                await appPerformance.measure(
                  Operation.commentSender,
                  () => evaluate(row),
                ),
              );
            }
          } else {
            for (var start = 0; start < inputs.length; start += width) {
              results.addAll(
                await Future.wait(
                  inputs
                      .getRange(start, start + width)
                      .map(
                        (row) => queue.sender(() => true, (_) => evaluate(row)),
                      ),
                ),
              );
            }
          }
        } finally {
          clock.stop();
          await appPerformance.stop();
        }
        final report = appPerformance.report!;
        final events = report.operations;
        expect(results, reference);
        expect(report.omittedSpans, 0);
        expect(report.spans.every((s) => s.outcome == Outcome.success), isTrue);
        expect(events[Operation.commentSender]?.duration.count, inputs.length);
        expect(
          events[Operation.commentQueue]?.duration.count,
          queued ? inputs.length : null,
        );
        if (pass < 0) return;
        final sample = {
          'system': Platform.operatingSystem,
          'model': text.package.tag,
          'path': path.name,
          'pass': pass,
          'samples': inputs.length,
          'width': width,
          'elapsedUs': clock.elapsedMicroseconds,
          for (final e in events.entries) e.key.name: e.value.duration,
        };
        // ignore: avoid_print
        print('PNF_REVIEW_PATH ${jsonEncode(sample)}');
      }

      const order = _Path.values;
      for (final path in order) {
        await run(path, -1);
      }
      // Rotate the starting path, then repeat the same orders in reverse.
      for (var pass = 0; pass < 2 * order.length; pass++) {
        final rotation = pass % order.length;
        final paths = [...order.skip(rotation), ...order.take(rotation)];
        for (final path in pass < order.length ? paths : paths.reversed) {
          await run(path, pass + 1);
        }
      }
    },
    skip: !ReplyInferenceWorker.supported,
  );
}
