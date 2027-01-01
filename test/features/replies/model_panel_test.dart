import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/application/model_library.dart';
import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/data/review_preferences.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/presentation/model_panel.dart';
import 'package:pilinarafuture/features/replies/presentation/model_prompt.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

import '../../support/model_source.dart';

void main() {
  late Directory root;
  late ModelLibrary library;
  late FakeModelSource source;
  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('review-settings');
    appSupportDirPath = root.path;
    Hive.init(root.path);
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.localCache = await Hive.openBox('localCache');
  });
  setUp(() async {
    final path = await root.createTemp('models');
    source = FakeModelSource();
    library = ModelLibrary(
      store: ModelStore(path),
      source: source,
      validate: (_) async {},
    );
    await library.open();
  });
  tearDown(() async {
    await library.close().timeout(const Duration(seconds: 5));
    await loadChineseStrings();
  });
  tearDownAll(() async {
    await ReplyFilter.shutdown();
    await Hive.close();
    await root.delete(recursive: true);
  });

  Widget host(Widget body, {bool reduced = false, double scale = 1}) =>
      MaterialApp(
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduced,
            textScaler: TextScaler.linear(scale),
          ),
          child: navigator!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: body)),
      );

  Future<void> size(WidgetTester tester, Size surface) async {
    await tester.binding.setSurfaceSize(surface);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets('selection is explicit and optional before any network request', (
    tester,
  ) async {
    await size(tester, const Size(360, 780));
    await tester.pumpWidget(host(const Text('offer')));
    final context = tester.element(find.text('offer'));
    final selection = chooseReviewModels(context, library);
    await tester.pumpAndSettle();
    expect(find.text('下载 4.5 MiB'), findsOneWidget);
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .map((tile) => tile.value),
      [true, true, false],
    );
    await tester.tap(find.text('正文模型'));
    await tester.tap(find.text('用户名模型'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('头像模型'));
    await tester.pumpAndSettle();
    expect(find.text('下载 85.0 MiB'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(await selection, {ReviewStage.image});
    expect(library.checked, isFalse);
    expect(source.received, isEmpty);
  });

  testWidgets(
    'disabled filtering is silent and declining is remembered locally',
    (tester) async {
      await tester.pumpWidget(host(const Text('home'), reduced: true));
      final context = tester.element(find.text('home'));
      final filter = ReplyFilter.instance;
      await tester.runAsync(() async {
        await filter.models.open();
        await filter.update({'enabled': false});
      });
      expect(await offerReviewModels(context, () {}), isTrue);
      expect(reviewPreferences.modelsPrompted, isFalse);
      await tester.runAsync(() => filter.update({'enabled': true}));
      late Future<bool> done;
      await tester.runAsync(() async {
        done = offerReviewModels(context, () {});
      });
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('暂不下载'));
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(() => done.timeout(const Duration(seconds: 5))),
        isTrue,
      );
      expect(reviewPreferences.modelsPrompted, isTrue);
      expect(await offerReviewModels(context, () {}), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(filter.models.empty, isTrue);
      expect(filter.models.checked, isFalse);
    },
  );

  testWidgets(
    'a temporary API limit expires locally without background network requests',
    (tester) async {
      await size(tester, const Size(360, 820));
      await tester.pumpWidget(
        host(ReviewModelPanel(library: library), reduced: true, scale: 1.35),
      );
      source.catalogLimit = ModelRateLimit(
        modelCatalogUri.host,
        const Duration(minutes: 2),
      );
      await library.refresh();
      await tester.pumpAndSettle();
      expect(library.checked, isFalse);
      final until = library.retryAt(null);
      expect(until, isNotNull);
      expect(library.retryAt(.image), until);
      expect(library.retryAt(.text), isNull);
      expect(library.retryAt(.username), isNull);
      expect(find.textContaining('GitHub 暂时限制了请求'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      bool enabled(String label) =>
          tester
              .widget<IconButton>(
                find.byWidgetPredicate(
                  (w) => w is IconButton && w.tooltip == label,
                ),
              )
              .onPressed !=
          null;
      expect(enabled('检查模型更新'), isFalse);
      expect(enabled('下载头像模型'), isFalse);
      expect(enabled('下载正文模型'), isTrue);
      source.catalogLimit = null;
      await library.refresh();
      await library.install(.image);
      expect(source.received, isEmpty);
      expect(source.checks, 1);
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
      expect(enabled('检查模型更新'), isTrue);
      expect(enabled('下载头像模型'), isTrue);
      expect(find.textContaining('GitHub 暂时限制了请求'), findsNothing);
      expect(source.checks, 1);
      await library.refresh();
      expect(library.checked, isTrue);
      expect(source.checks, 2);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'settings can update, preserve current files on errors and confirm removal',
    (tester) async {
      await size(tester, const Size(360, 800));
      await tester.pumpWidget(host(ReviewModelPanel(library: library)));
      expect(find.textContaining('未下载 · v1.3.0'), findsNWidgets(3));
      expect(source.received, isEmpty);
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('检查模型更新'));
        await _idle(library);
      });
      await tester.pumpAndSettle();
      expect(library.checked, isTrue);
      expect(find.textContaining('未下载 · v2.0.0'), findsNWidgets(2));
      await tester.runAsync(() => library.install(.text));
      await tester.pumpAndSettle();
      expect(find.text('已安装 · v2.0.0 · 3 B'), findsOneWidget);
      source.tag = 'v2.1.0';
      source.files[ModelAsset.compact] = [9, 8, 7, 6];
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('检查模型更新'));
        await _idle(library);
      });
      await tester.pumpAndSettle();
      expect(find.byTooltip('更新正文模型'), findsOneWidget);
      expect(find.text('可更新至 v2.1.0 · 下载 4 B'), findsOneWidget);
      source.offline = true;
      await tester.runAsync(() => library.install(.text));
      await tester.pumpAndSettle();
      expect(find.textContaining('当前模型仍可继续使用'), findsOneWidget);
      await tester.runAsync(() => tester.tap(find.byTooltip('移除正文模型')));
      await tester.pumpAndSettle();
      expect(find.text('移除正文模型？'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(library.installed(.text)?.package.tag, 'v2.0.0');
      await tester.runAsync(() => tester.tap(find.byTooltip('移除正文模型')));
      await tester.pumpAndSettle();
      await tester.runAsync(() => tester.tap(find.text('移除')));
      await tester.pumpAndSettle();
      await tester.runAsync(() => _idle(library));
      await tester.pumpAndSettle();
      expect(library.installed(.text), isNull);
      expect(find.byTooltip('下载正文模型'), findsOneWidget);
    },
  );

  testWidgets(
    'one transfer at a time and cancel keeps the settings page usable',
    (tester) async {
      await tester.pumpWidget(
        host(ReviewModelPanel(library: library), reduced: true),
      );
      late Completer<void> proceed;
      await tester.runAsync(() async {
        final ready = Completer<void>();
        proceed = Completer<void>();
        source.wait = (_) {
          ready.complete();
          return proceed.future;
        };
        await library.refresh();
        await tester.tap(find.byTooltip('下载正文模型'));
        await ready.future.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      expect(find.text('下载中 · 100%'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        1,
      );
      await tester.tap(find.byTooltip('取消当前操作'));
      await tester.pumpAndSettle();
      expect(find.text('正在取消'), findsOneWidget);
      await tester.runAsync(() async {
        proceed.complete();
        await _idle(library);
      });
      await tester.pumpAndSettle();
      expect(library.empty, isTrue);
      expect(find.byTooltip('下载正文模型'), findsOneWidget);
    },
  );

  testWidgets('queue is visible after the download action expires', (
    tester,
  ) async {
    await tester.pumpWidget(host(ReviewModelPanel(library: library)));
    late Completer<void> proceed;
    late Future<void> task;
    await tester.runAsync(() async {
      final ready = Completer<void>();
      proceed = Completer<void>();
      source.wait = (_) {
        ready.complete();
        return proceed.future;
      };
      await library.refresh();
      task = startReviewDownloads(
        tester.element(find.byType(ReviewModelPanel)),
        library,
        {ReviewStage.text, ReviewStage.username},
        () {},
      );
      await ready.future.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('等待下载'), findsOneWidget);
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isFalse);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.textContaining('等待下载'), findsOneWidget);
    await tester.tap(find.byTooltip('取消当前操作'));
    await tester.runAsync(() async {
      proceed.complete();
      await task.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('等待下载'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(library.empty, isTrue);
  });

  test(
    'last classifier and unverified download have distinct statuses',
    () async {
      addTearDown(loadChineseStrings);
      final image = bundledCatalog[ReviewStage.image]!;
      final saved = image.graph.size;
      expect(modelSize(saved), modelSize(image.bytes));
      expect(pausedModelStatus(image, saved), '已暂停 · v1.3.0 · 还需下载 14.2 KiB');
      expect(pausedModelStatus(image, image.bytes - 1), contains('还需下载 1 B'));
      expect(pausedModelStatus(image, image.bytes), contains('等待校验'));
      await loadAppStrings(const [englishLocale]);
      expect(
        pausedModelStatus(image, saved),
        'Paused · v1.3.0 · 14.2 KiB left',
      );
      expect(
        pausedModelStatus(image, image.bytes),
        contains('awaiting verification'),
      );
    },
  );

  testWidgets('pause, confirm discard and resume from a restored byte range', (
    tester,
  ) async {
    await size(tester, const Size(360, 780));
    await tester.pumpWidget(host(ReviewModelPanel(library: library)));
    await tester.runAsync(() async {
      await library.refresh();
      final ready = Completer<void>();
      source.wait = (cancel) async {
        ready.complete();
        await cancel.whenCancel;
      };
      await tester.tap(find.byTooltip('下载正文模型'));
      await ready.future.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(find.byTooltip('暂停下载正文模型'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('暂停下载正文模型'));
      await _idle(library);
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('已暂停 · v2.0.0'), findsOneWidget);
    await tester.runAsync(() => tester.tap(find.byTooltip('清除正文模型下载进度')));
    await tester.pumpAndSettle();
    expect(find.text('清除正文模型下载进度？'), findsOneWidget);
    await tester.runAsync(() => tester.tap(find.text('清除进度')));
    await tester.pumpAndSettle();
    await tester.runAsync(() => _idle(library));
    await tester.pumpAndSettle();
    expect(library.paused(ReviewStage.text), isNull);
    expect(find.textContaining('已暂停'), findsNothing);
    source
      ..wait = null
      ..limit = 1;
    await tester.runAsync(() => library.install(ReviewStage.text));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 B / 3 B'), findsOneWidget);
    source.limit = null;
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('继续下载正文模型'));
      await _idle(library);
    });
    await tester.pumpAndSettle();
    expect(source.offsets, [0, 0, 1]);
    expect(find.textContaining('已安装 · v2.0.0'), findsOneWidget);
    expect(find.textContaining('已暂停'), findsNothing);
  });
  for (final reduced in [false, true]) {
    testWidgets(
      'narrow English prompt and settings, large type, motion reduced=$reduced',
      (tester) async {
        await tester.runAsync(() => loadAppStrings(const [englishLocale]));
        await size(tester, const Size(320, 600));
        await tester.pumpWidget(
          host(
            ReviewModelPanel(library: library),
            reduced: reduced,
            scale: 1.75,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('AI comment models'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final context = tester.element(find.byType(ReviewModelPanel));
        final result = chooseReviewModels(context, library);
        await tester.pumpAndSettle();
        expect(find.text('Download AI comment models?'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(await result, isNull);
      },
    );
  }
}

Future<void> _idle(ModelLibrary library) async {
  if (!library.busy) return;
  final done = Completer<void>();
  void changed() {
    if (!library.busy && !done.isCompleted) done.complete();
  }

  library.addListener(changed);
  try {
    await done.future.timeout(const Duration(seconds: 5));
  } finally {
    library.removeListener(changed);
  }
}
