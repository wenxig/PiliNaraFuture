import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/option_item.dart';
import 'package:pilinarafuture/features/player/presentation/cdn_node_dialog.dart';
import 'package:pilinarafuture/features/player/presentation/cdn_select_dialog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/settings/cdn.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadChineseStrings();
    localBoxes.setting = await Hive.openBox(
      'cdn-settings',
      bytes: Uint8List(0),
    );
    localBoxes.localCache = await Hive.openBox(
      'cdn-cache',
      bytes: Uint8List(0),
    );
    addTearDown(Hive.close);
    await localBoxes.localCache.put(
      LocalCacheKey.cdnNodeList,
      jsonEncode({
        '上海': List.generate(80, (i) => 'cn-sh-ct-01-$i.bilivideo.com'),
        '北京': ['cn-bj-ct-02-01.bilivideo.com'],
      }),
    );
  });

  test('a new builtin selection supersedes the custom host after a single store update', () async {
    await prefs.chooseCdn(const CdnCustomResult('a.bilivideo.com'));
    expect(prefs.customCdnHost, 'a.bilivideo.com');
    await prefs.chooseCdn(const CdnBuiltinResult(CDNService.ali));
    expect(prefs.customCdnHost, isNull);
    expect(prefs.cdnService, CDNService.ali);
    await prefs.chooseCdn(const CdnCustomResult('b.bilivideo.com'));
    await prefs.chooseCdn(const CdnClearCustomResult());
    expect(prefs.customCdnHost, isNull);
    expect(prefs.cdnService, CDNService.ali);
    await prefs.reset(K.disableAudioCDN);
    await localBoxes.setting.clear();
    expect(prefs.cdnService, CDNService.backupUrl);
  });

  testWidgets(
    'a compact window keeps live nodes scrollable and returns the selected host',
    (tester) async {
      String? picked;
      await tester.binding.setSurfaceSize(const Size(360, 420));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await prefs.write(K.liveCdnUrl.to('https://cn-sh-ct-01-0.bilivideo.com'));
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Material(
              child: TextButton(
                onPressed: () async {
                  picked = await showAppDialog<String>(
                    context: context,
                    builder: (_) => const CdnNodeDialog(isLive: true),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('上海'), findsOneWidget);
      expect(find.byType(M3eOptionItem).evaluate().length, lessThan(16));
      const host = 'cn-sh-ct-01-3.bilivideo.com';
      await tester.scrollUntilVisible(
        find.text(host),
        130,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(host));
      await tester.pumpAndSettle();
      expect(picked, host);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a builtin selection can be applied without probing', (
    tester,
  ) async {
    CdnSelectResult? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Material(
            child: TextButton(
              onPressed: () async {
                picked = await showAppDialog<CdnSelectResult>(
                  context: context,
                  builder: (_) => const CdnSelectDialog(speedTest: false),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CDNService.ali.desc));
    await tester.pumpAndSettle();
    expect((picked as CdnBuiltinResult).service, CDNService.ali);
  });
}
