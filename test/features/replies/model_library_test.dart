import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/model_library.dart';
import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';

import '../../support/model_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const text = ReviewStage.text;
  const username = ReviewStage.username;
  const image = ReviewStage.image;

  test('published baseline has three self-contained descriptions and no external paths', () {
    for (final entry in bundledCatalog.entries) {
      final pack = entry.value;
      final restored = ModelPackage.fromRelease(
        jsonDecode(jsonEncode(pack.toJson())),
      )[entry.key]!;
      expect(restored.sameWeights(pack), isTrue);
      for (final blob in pack.files) {
        final sources = modelLocations(pack, blob);
        final legacy = blob.asset == ModelAsset.classifier;
        expect(
          sources.map((source) => source.uri.host),
          legacy
              ? ['api.github.com', 'raw.githubusercontent.com']
              : ['github.com'],
        );
        for (final source in sources) {
          expect(source.uri.scheme, 'https');
          expect(source.uri.pathSegments.last, blob.asset.filename);
          expect(
            source.accept,
            source.uri.host == 'api.github.com'
                ? 'application/vnd.github.raw+json'
                : null,
          );
        }
        if (legacy) {
          final ref = sources.first.uri.queryParameters['ref'];
          expect(ref, matches(RegExp(r'^[0-9a-f]{40}$')));
          expect(sources.last.uri.pathSegments, contains(ref));
          expect(
            sources.first.uri.path,
            endsWith('/contents/inference/image/classifier.npz'),
          );
        }
      }
    }
    expect(bundledCatalog[image]!.bytes, 89131515);
    expect(
      bundledCatalog[text]!.bytes + bundledCatalog[username]!.bytes,
      4711781,
    );
  });

  test('only stable complete packages can replace installed graphs', () {
    final src = FakeModelSource();
    final known = src.release;
    final asset =
        (known['assets']! as List<Object?>).first! as Map<String, Object>;
    final invalid = <Map<String, Object>>[
      {...known, 'prerelease': true},
      {...known, 'draft': true},
      for (final tag in [
        'v2.0-beta',
        '../../3.4.0',
        'v2.0.0\n',
        'v10000000000.0.0',
      ])
        {...known, 'tag_name': tag},
      {
        ...known,
        'assets': [asset, asset],
      },
      {
        ...known,
        'assets': [
          {...asset, 'digest': 'sha256:xxx'},
        ],
      },
      {
        ...known,
        'assets': [
          {...asset, 'size': 0},
        ],
      },
      {
        ...known,
        'assets': [
          {...asset, 'size': 1024 * 1024 * 1024},
        ],
      },
      {
        ...known,
        'assets': [
          {...asset, 'name': '../compact.onnx'},
        ],
      },
      {
        ...known,
        'assets': [
          {...asset, 'name': 'username-tree.onnx'},
        ],
      },
      {
        ...known,
        'assets': [
          {...asset, 'name': 'image-clip-encoder.onnx'},
        ],
      },
    ];
    for (final value in invalid) {
      expect(() => ModelPackage.fromRelease(value), throwsFormatException);
    }
    final release = ModelPackage.fromRelease({
      ...known,
      'assets': [
        {...asset, 'browser_download_url': 'https://example.invalid/x'},
        {...asset, 'name': 'compact-username.onnx'},
        {...asset, 'name': 'sequence.onnx'},
      ],
    });
    final selected = release[text]!;
    expect(selected.graph.asset, ModelAsset.named);
    expect(
      modelLocations(selected, selected.graph).single.uri.host,
      'github.com',
    );
    expect(release.keys, [text]);
  });

  late Directory root;
  late ModelStore store;
  late ModelLibrary library;
  late FakeModelSource source;
  late List<ReviewStage> revisions;
  late List<Installation> events;
  late List<InstalledModel> tested;
  late bool reject;
  ModelLibrary create() => ModelLibrary(
    store: store,
    source: source,
    onChange: (s) async {
      revisions.add(s);
    },
    validate: (m) async {
      tested.add(m);
      expect(File(m.graph).existsSync(), isTrue);
      if (m.sidecar case final path?) expect(File(path).existsSync(), isTrue);
      if (reject) throw StateError('internal');
    },
  );
  Future<List<File>> files() =>
      root.list(recursive: true).where((e) => e is File).cast<File>().toList();
  setUp(() async {
    root = await Directory.systemTemp.createTemp('pili-model-');
    store = ModelStore(root);
    source = FakeModelSource();
    tested = [];
    revisions = [];
    events = [];
    reject = false;
    library = create()
      ..addListener(() {
        if (library.progress case final value?) events.add(value);
      });
  });
  tearDown(() async {
    appPerformance.clear();
    await library.close();
    await root.delete(recursive: true);
  });

  test(
    'model reports link each stage to its install and count only checked files',
    () async {
      appPerformance.start();
      await library.refresh();
      await library.install(username);
      source.tag = 'v3.0.0';
      source.files[ModelAsset.features] = [8];
      await library.refresh();
      await library.install(username);
      await library.install(username);
      await library.remove(username);
      await appPerformance.stop();
      final report = appPerformance.report!;
      final files = report.caches[CacheKind.reviewFile]!;
      expect((files.hits, files.misses, files.shared), (1, 3, 0));
      List<SpanSample> spans(Operation op) =>
          report.spans.where((s) => s.operation == op).toList();
      expect(spans(.modelRestore), hasLength(1));
      expect(spans(.modelCheck), hasLength(2));
      expect(spans(.modelRemove), hasLength(1));
      final installs = spans(.modelInstall);
      expect(installs, hasLength(2));
      final update = report.spans.where((s) => s.parent == installs.last.id);
      expect(update.map((s) => s.operation), [
        Operation.modelReuse,
        Operation.modelReuse,
        Operation.modelDownload,
        Operation.modelVerify,
        Operation.modelValidate,
        Operation.modelActivate,
      ]);
      expect(report.spans.every((s) => s.outcome == Outcome.success), isTrue);
      final raw = jsonEncode(report);
      for (final sensitive in [
        root.path,
        source.tag,
        ModelAsset.names.filename,
      ]) {
        expect(raw, isNot(contains(sensitive)));
      }
    },
  );

  test(
    'a cancelled transfer that throws stays separate from a checksum failure',
    () async {
      await library.refresh();
      source.wait = (token) {
        library.cancel();
        return Future.error(token.cancelError!);
      };
      appPerformance.start();
      await library.install(text);
      expect(library.issue(text), isNull);
      source
        ..wait = null
        ..damage = ModelAsset.compact;
      await library.install(text);
      expect(library.issue(text), ModelIssue.checksum);
      await appPerformance.stop();
      final spans = appPerformance.report!.spans;
      Iterable<Outcome> outcomes(Operation op) =>
          spans.where((s) => s.operation == op).map((s) => s.outcome);
      expect(outcomes(.modelInstall), [Outcome.cancelled, Outcome.failed]);
      expect(outcomes(.modelDownload), [Outcome.cancelled, Outcome.success]);
      expect(outcomes(.modelVerify), [Outcome.failed]);
      expect(outcomes(.modelActivate), isEmpty);
    },
  );

  test(
    'cancelling the first transfer also stops the rest of the selection',
    () async {
      await library.refresh();
      final ready = Completer<void>();
      final end = Completer<void>();
      source.wait = (_) {
        ready.complete();
        return end.future;
      };
      final task = library.installSelection({text, username});
      await ready.future;
      expect(library.queued(username), isTrue);
      expect(library.queued(text), isFalse);
      library.cancel();
      expect(library.queued(username), isFalse);
      end.complete();
      await task;
      expect(library.busy, isFalse);
      expect(library.empty, isTrue);
      expect(source.received, [ModelAsset.compact]);
      expect(library.issue(text), isNull);
    },
  );

  test('no request before consent and no duplicate downloads during a pending transfer', () async {
    await library.open();
    expect(library.empty, isTrue);
    expect(source.received, isEmpty);
    expect(library.checked, isFalse);
    await library.refresh();
    expect(library.downloadSize(text), 3);
    final started = Completer<void>();
    final proceed = Completer<void>();
    source.wait = (_) {
      started.complete();
      return proceed.future;
    };
    final transfer = library.install(text);
    await started.future;
    await library.install(text);
    await library.remove(text);
    await library.refresh();
    expect(library.empty, isTrue);
    expect(source.received, [ModelAsset.compact]);
    proceed.complete();
    await transfer;
    expect(library.issue(text), isNull);
    expect(revisions, [text]);
    expect(library.downloadSize(text), 0);
    expect(library.installed(text)!.package.tag, 'v2.0.0');
    expect(
      events.map((e) => e.job),
      containsAllInOrder([
        ModelJob.checking,
        ModelJob.download,
        ModelJob.verify,
        ModelJob.test,
        ModelJob.activate,
      ]),
    );
    expect(tested, hasLength(1));
    expect(
      (await files()).map((e) => e.path).where((s) => s.endsWith('.part')),
      isEmpty,
    );
    await library.install(text);
    expect(revisions, [text]);
  });

  test('failed validation and checksum errors leave the last good version active through restart', () async {
    await library.refresh();
    await library.install(text);
    final old = library.installed(text)!;
    source.tag = 'v2.10.0';
    source.files[ModelAsset.compact] = [4, 5, 6];
    source.damage = ModelAsset.compact;
    await library.refresh();
    expect(library.updateAvailable(text), isTrue);
    await library.install(text);
    expect(library.issue(text), ModelIssue.checksum);
    expect(tested, hasLength(1));
    source.damage = null;
    reject = true;
    await library.install(text);
    expect(library.issue(text), ModelIssue.incompatible);
    expect(library.installed(text), old);
    expect((await files()), hasLength(2));
    expect((await store.restore(text))!.graph, old.graph);
    expect(revisions, [text]);
    reject = false;
    await library.install(text);
    expect(library.issue(text), isNull);
    expect(File(old.graph).existsSync(), isFalse);
    expect(revisions, [text, text]);
    final relaunched = create();
    await relaunched.open();
    expect(relaunched.installed(text)!.package.tag, 'v2.10.0');
    source.tag = 'v2.9.9';
    await relaunched.refresh();
    expect(relaunched.latest(text).tag, 'v2.10.0');
    await relaunched.close();
  });

  test('a transfer limit preserves partial bytes, blocks repeat starts and still allows removal', () async {
    await library.refresh();
    source.limit = 2;
    await library.install(text);
    expect(library.downloadSize(text), 1);
    source
      ..limit = null
      ..transferLimit = const ModelRateLimit(
        'github.com',
        Duration(minutes: 3),
      );
    await library.install(text);
    final until = library.retryAt(text);
    expect(until, isNotNull);
    expect(library.retryAt(username), until);
    expect(library.retryAt(null), isNull);
    expect(library.downloadSize(text), 1);
    expect(library.paused(text)?.received, 2);
    expect(library.issue(text), isNull);
    source.transferLimit = null;
    await library.installSelection({username, text});
    await library.refresh();
    expect(source.checks, 2);
    expect(source.received, [ModelAsset.compact, ModelAsset.compact]);
    expect(source.offsets, [0]);
    await library.discard(text);
    expect(library.paused(text), isNull);
    expect(await store.pending(text), isNull);
    expect(library.retryAt(text), until);
    await library.close();
    expect(library.retryAt(text), isNull);
  });

  test('resume the exact suffix after a disconnect and a relaunch without automatic network', () async {
    await library.refresh();
    source.limit = 2;
    await library.install(text);
    expect(library.issue(text), ModelIssue.network);
    expect(library.paused(text)?.received, 2);
    expect(library.downloadSize(text), 1);
    expect(library.installed(text), isNull);
    expect(source.offsets, [0]);
    expect(tested, isEmpty);
    await library.close();
    library = create();
    await library.open();
    expect(library.paused(text)?.received, 2);
    expect(library.downloadSize(text), 1);
    expect(source.offsets, [0]);
    source.limit = null;
    await library.install(text);
    expect(source.offsets, [0, 2]);
    expect(tested, hasLength(1));
    expect(library.paused(text), isNull);
    expect(await store.pending(text), isNull);
    expect(library.issue(text), isNull);
    expect(await File(library.installed(text)!.graph).readAsBytes(), [1, 2, 3]);
  });

  test(
    'discarding a paused update leaves the prior pair and unrelated data alone',
    () async {
      await library.refresh();
      await library.install(username);
      final old = library.installed(username)!;
      source
        ..tag = 'v3.0.0'
        ..files[ModelAsset.features] = [7, 8, 9]
        ..limit = 1;
      await library.refresh();
      await library.install(username);
      expect(library.installed(username), old);
      expect(library.downloadSize(username), 2);
      expect(library.paused(username)?.received, 3);
      await library.discard(username);
      expect(library.paused(username), isNull);
      expect(library.downloadSize(username), 3);
      expect((await store.restore(username))!.sidecar, old.sidecar);
      expect(await files(), hasLength(3));
      expect(revisions, [username]);
    },
  );

  test(
    'a corrupt prefix never reaches the detector or replaces a working release',
    () async {
      await library.refresh();
      await library.install(text);
      final old = library.installed(text)!;
      source
        ..tag = 'v3.0.0'
        ..files[ModelAsset.compact] = [4, 5, 6]
        ..limit = 1;
      await library.refresh();
      await library.install(text);
      final part = (await files()).singleWhere((e) => e.path.endsWith('.part'));
      await part.writeAsBytes([9]);
      source.limit = null;
      await library.install(text);
      expect(library.issue(text), ModelIssue.checksum);
      expect(library.paused(text), isNull);
      expect(part.existsSync(), isFalse);
      expect(library.installed(text), old);
      expect(tested, hasLength(1));
      await library.install(text);
      expect(library.issue(text), isNull);
      expect(library.installed(text)!.package.tag, 'v3.0.0');
      expect(source.offsets, [0, 0, 1, 0]);
    },
  );

  test(
    'paused download stays bound to the selected package across a new update',
    () async {
      await library.refresh();
      source.limit = 1;
      await library.install(text);
      source
        ..tag = 'v3.0.0'
        ..files[ModelAsset.compact] = [4, 5]
        ..limit = null;
      await library.refresh();
      expect(library.paused(text)!.package.tag, 'v2.0.0');
      expect(library.latest(text).tag, 'v3.0.0');
      await library.discard(text);
      await library.install(text);
      expect(source.offsets, [0, 0]);
      expect(await File(library.installed(text)!.graph).readAsBytes(), [4, 5]);
    },
  );

  test('an unchanged graph survives a companion update, then removal releases both', () async {
    await library.refresh();
    await library.install(username);
    final old = library.installed(username)!;
    source.tag = 'v3.0.0';
    await library.refresh();
    expect(library.updateAvailable(username), isFalse);
    source.tag = 'v3.0.1';
    source.files[ModelAsset.features] = [7];
    await library.refresh();
    expect(library.downloadSize(username), 1);
    await library.install(username);
    expect(library.installed(username)!.graph, old.graph);
    expect(File(old.sidecar!).existsSync(), isFalse);
    expect(source.received, [
      ModelAsset.names,
      ModelAsset.features,
      ModelAsset.features,
    ]);
    await library.install(text);
    await library.remove(username);
    expect(library.installed(username), isNull);
    expect(library.installed(text), isNotNull);
    expect(File(old.graph).existsSync(), isFalse);
    expect(await store.restore(username), isNull);
    expect(revisions, [username, username, text, username]);
  });

  for (final phase in [ModelJob.download, ModelJob.verify, ModelJob.test]) {
    test(
      'cancel in $phase cannot publish a partially installed pair',
      () async {
        await library.refresh();
        library.addListener(() {
          final current = library.progress;
          if (current?.job == phase && source.received.isNotEmpty) {
            library.cancel();
          }
        });
        await library.install(username);
        expect(revisions, isEmpty);
        expect(library.empty, isTrue);
        expect(library.busy, isFalse);
        expect(library.issue(username), isNull);
        expect(await files(), isEmpty);
      },
    );
  }

  test(
    'closing during transfer preserves unverified bytes without activating a model',
    () async {
      await library.refresh();
      final started = Completer<CancelToken>();
      source.wait = (t) async {
        started.complete(t);
        await t.whenCancel;
      };
      final transfer = library.install(text);
      final token = await started.future;
      await library.close();
      expect(token.isCancelled, isTrue);
      expect(await store.restore(text), isNull);
      expect((await store.pending(text))?.received, 3);
      await transfer;
      expect(revisions, isEmpty);
    },
  );

  test(
    'offline updates and damaged files have recoverable local state',
    () async {
      await library.refresh();
      await library.install(text);
      source.offline = true;
      await library.refresh();
      expect(library.catalogIssue, ModelIssue.network);
      await library.install(username);
      expect(library.issue(username), ModelIssue.network);
      final path = library.installed(text)!.graph;
      await File(path).writeAsBytes([1, 1, 1]);
      final next = create();
      await next.open();
      expect(next.issue(text), ModelIssue.checksum);
      expect(next.installed(text), isNull);
      source.offline = false;
      await next.refresh();
      await next.install(text);
      expect(next.issue(text), isNull);
      expect(await File(path).readAsBytes(), [1, 2, 3]);
      await next.close();
    },
  );

  test(
    'removal retires outstanding readers before removing their graph',
    () async {
      final retiring = Completer<void>();
      final proceed = Completer<void>();
      var removing = false;
      final owner = ModelLibrary(
        store: store,
        source: source,
        validate: (_) async {},
        onChange: (stage) async {
          if (removing) {
            retiring.complete();
            await proceed.future;
          }
        },
      );
      addTearDown(owner.close);
      await owner.refresh();
      await owner.install(text);
      final file = File(owner.installed(text)!.graph);
      removing = true;
      final pending = owner.remove(text);
      await retiring.future;
      expect(owner.canCancel, isFalse);
      expect(owner.installed(text), isNull);
      expect(await store.restore(text), isNull);
      expect(file.existsSync(), isTrue);
      proceed.complete();
      await pending;
      expect(file.existsSync(), isFalse);
    },
  );

  test(
    'startup discards abandoned staging files and preserves unrelated data',
    () async {
      final dir = await Directory.fromUri(root.uri.resolve('text/')).create();
      final own = File.fromUri(dir.uri.resolve('${'a' * 64}.part'));
      final unrelated = File.fromUri(dir.uri.resolve('notes'));
      await own.writeAsString('partial');
      await unrelated.writeAsString('keep');
      await library.open();
      expect(library.empty, isTrue);
      expect(own.existsSync(), isFalse);
      expect(unrelated.readAsStringSync(), 'keep');
    },
  );
}
