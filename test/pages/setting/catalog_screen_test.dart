import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/view.dart';
import 'package:pilinarafuture/pages/settings_search/view.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final folder = await Directory.systemTemp.createTemp('pili_settings_ui_');
    addTearDown(() async {
      await Hive.close();
      await folder.delete(recursive: true);
    });
    appSupportDirPath = folder.path;
    Hive.init(folder.path);
    appStorage.regAdapter();
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.video = await Hive.openBox('video');
    localBoxes.localCache = await Hive.openBox('localCache');
    await accountRecords.open();
  });

  testWidgets(
    'a split window retains category navigation and collapses only when needed',
    (tester) async {
      Future<void> size(Size size) async {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
      }

      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(1080, 680));
      await tester.pumpWidget(const MaterialApp(home: SettingPage()));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogPage), findsOneWidget);
      final second = categories.where(visibleSetting).elementAt(1);
      await tester.tap(find.text(tr(second.title)).first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CatalogPage>(find.byType(CatalogPage)).group,
        same(second),
      );
      await size(const Size(490, 400));
      expect(find.byType(CatalogPage), findsNothing);
      await size(const Size(1080, 680));
      expect(
        tester.widget<CatalogPage>(find.byType(CatalogPage)).group,
        same(second),
      );
      await size(const Size(360, 680));
      expect(find.byType(CatalogPage), findsNothing);
    },
  );

  testWidgets(
    'global search separates empty input, no results and a matching combined query',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SettingsSearchPage()));
      await tester.pumpAndSettle();
      expect(find.text(tr('settings.queryHelp')), findsOneWidget);
      final input = find.byType(TextField);
      Future<void> enter(String text) async {
        await tester.enterText(input, text);
        await tester.pump(const Duration(milliseconds: 210));
        await tester.pumpAndSettle();
      }

      await enter('no-such-setting-here');
      expect(find.text(tr('settings.empty')), findsOneWidget);
      await enter('  连续播放   shORts  视频自动进入  ');
      final label = tr('pages.setting.models.play_settings.title_3bb78195');
      expect(find.text(label), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(prefs.read(K.autoShortsMode), isTrue);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.text(tr('settings.queryHelp')), findsOneWidget);
    },
  );
}
