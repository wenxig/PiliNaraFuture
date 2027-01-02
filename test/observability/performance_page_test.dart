import 'dart:convert';
import 'dart:ui' show FrameTiming;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/export.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/setting/pages/performance.dart';
import 'package:pilinarafuture/pages/setting/pages/performance_summary.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';

void main() {
  test(
    'searchable action and every scene and operation have localized names',
    () async {
      expect(findSettingNode('performance')?.action, SettingAction.performance);
      addTearDown(loadChineseStrings);
      for (final locale in appLocales) {
        await loadAppStrings([locale]);
        for (final key in [
          for (final s in Scene.values) 'performance.scene.${s.name}',
          for (final kind in CacheKind.values) 'performance.cache.${kind.name}',
          for (final resource in ResourceKind.values)
            'performance.resource.${resource.name}',
          for (final outcome in Outcome.values)
            'performance.outcome.${outcome.name}',
          for (final op in Operation.values) 'performance.op.${op.name}',
        ]) {
          expect(tr(key), isNot(key));
        }
      }
    },
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'record, return, inspect, export and clear with reduced motion $reduced',
      (tester) async {
        final monitor = PerformanceMonitor()..scene = Scene.settings;
        addTearDown(monitor.dispose);
        Map<String, dynamic>? saved;
        String? summary;
        await tester.binding.setSurfaceSize(const Size(360, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        Widget app() => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: PerformancePage(
              monitor: monitor,
              save: (report, format) async {
                if (format == PerformanceFormat.txt) {
                  summary = report.readable;
                  return;
                }
                saved = jsonDecode(
                  utf8.decode(encodeReport(report)),
                ) as Map<String, dynamic>;
              },
            ),
          ),
        );
        await tester.pumpWidget(app());
        await tester.tap(find.text(tr('performance.start')));
        await tester.pumpAndSettle();
        expect(monitor.recording, isTrue);
        await tester.pumpWidget(const SizedBox());
        expect(monitor.recording, isTrue);
        monitor.begin(Operation.seek)?.end();
        monitor
          ..recordCache(.replyReview, .hit)
          ..recordCache(.replyReview, .shared)
          ..recordCache(.replyReview, .miss);
        monitor.begin(Operation.api)?.end(Outcome.failed);
        await tester.pumpWidget(app());
        final number = tester.platformDispatcher.frameData.frameNumber;
        tester.platformDispatcher.onReportTimings?.call([
          FrameTiming(
            frameNumber: number,
            vsyncStart: 0,
            buildStart: 0,
            buildFinish: 1500,
            rasterStart: 1750,
            rasterFinish: 30000,
            rasterFinishWallTime: 30000,
          ),
        ]);
        await tester.tap(find.text(tr('performance.stop')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(monitor.report, isNotNull);
        await tester.tap(find.text(tr('performance.export')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(tr('performance.exportText')));
        await tester.pumpAndSettle();
        expect(summary, contains(tr('performance.imageCache')));
        expect(summary, contains(tr('performance.op.seek')));
        expect(summary, contains('P95'));
        expect(summary, contains('33.3%'));
        expect(summary, contains(tr('performance.cache.replyReview')));
        expect(saved!['caches']['replyReview'], {
          'hits': 1,
          'shared': 1,
          'misses': 1,
        });
        expect(saved!['schema'], 1);
        expect(saved!['build'], 'debug');
        expect(saved!['platform'], isA<String>());
        expect(saved!['operations']['api']['outcomes']['failed'], 1);
        if (number >= 0) {
          expect(saved!['summary']['overBudget'], 1);
          expect(saved!['summary']['overBudgetByHz'], {
            '60': 1,
            '90': 1,
            '120': 1,
          });
          expect(summary, contains(monitor.report!.frameStats.reference));
          expect(find.text(monitor.report!.frameStats.reference), findsWidgets);
          expect(saved!['summary']['uiOnly'], 0);
          expect(saved!['summary']['rasterOnly'], 1);
          expect(saved!['summary']['both'], 0);
          expect(summary, contains(tr('performance.frameCauses', [0, 1, 0])));
          expect(find.text('P95 28.25 ms'), findsOneWidget);
        }
        final seek = find.byKey(const ValueKey(Operation.seek));
        await tester.scrollUntilVisible(seek, 180);
        await tester.pumpAndSettle();
        await tester.tap(seek);
        await tester.pumpAndSettle();
        expect(find.text(tr('performance.success')), findsOneWidget);
        await tester.tap(find.byTooltip(tr('performance.clear')));
        await tester.pumpAndSettle();
        expect(monitor.report, isNull);
        expect(find.text(tr('performance.start')), findsOneWidget);
      },
    );
  }

  testWidgets(
    'failed export preserves a report and works at large font sizes',
    (tester) async {
      final monitor = PerformanceMonitor()..start();
      addTearDown(monitor.dispose);
      monitor.begin(Operation.navigation)?.end();
      await monitor.stop();
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: PerformancePage(
              monitor: monitor,
              save: (report, format) async => throw StateError('sensitive'),
            ),
          ),
        ),
      );
      final export = find.text(tr('performance.export'));
      await tester.ensureVisible(export);
      await tester.tap(export);
      await tester.pumpAndSettle();
      expect(find.text(tr('performance.exportFailed')), findsOneWidget);
      expect(monitor.report, isNotNull);
      expect(find.textContaining('sensitive'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey(Operation.navigation)),
        200,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
