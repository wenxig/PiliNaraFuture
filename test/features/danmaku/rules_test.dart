import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/danmaku/data/rules.dart';
import 'package:pilinarafuture/features/danmaku/presentation/local_senders.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Box<dynamic> box;
  late Settings settings;
  late DanmakuRules rules;
  setUpAll(() async {
    appStorage.regAdapter();
    box = await Hive.openBox('localCache', bytes: Uint8List(0));
    await loadAppStrings([englishLocale]);
    addTearDown(Hive.close);
  });
  setUp(() async {
    await box.clear();
    settings = Settings(LocalBoxes()..localCache = box);
    rules = DanmakuRules(settings);
  });
  test('opaque sender ids remain local, separate from account ids and synced filters', () async {
    final line = DanmakuElem(midHash: 'e123f');
    final old = rules.current;
    expect(old.remove(line), false);
    await Future.wait([rules.blockLocal('e123f'), rules.blockLocal('12345')]);
    await rules.blockLocal('e123f');
    expect(rules.current.remove(line), true);
    expect(rules.local, ['e123f', '12345']);
    expect(settings.stored(K.blackMids), isNull);
    expect(settings.stored(K.danmakuFilterRules), isNull);
    await rules.replaceSynced(RuleFilter(['word'], [], ['555']));
    await rules.addSynced('777');
    expect(
      rules.current.dmUid,
      unorderedEquals(['555', '777', 'e123f', '12345']),
    );
    expect(rules.current, same(rules.current));
    expect(rules.current.remove(DanmakuElem(content: 'word')), true);
    await rules.unblockLocal('e123f');
    expect(rules.current.remove(line), false);
    expect(DanmakuRules(settings).local, ['12345']);
    expect(
      settings.stored(K.danmakuFilterRules)!.dmUid,
      unorderedEquals(['555', '777']),
    );
  });
  test(
    'a synced rule remains active after unblocking the local copy',
    () async {
      await rules.blockLocal('e12');
      await rules.addSynced('e12');
      expect(rules.current.count, 1);
      await rules.unblockLocal('e12');
      expect(rules.current.count, 1);
      await rules.replaceSynced(RuleFilter.empty());
      expect(rules.current.isEmpty, true);
    },
  );
  testWidgets('sender can be unblocked without syncing or reporting', (
    tester,
  ) async {
    await rules.blockLocal('d18c80');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showLocalDanmakuSenders(context, store: rules),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('d18c80'), findsOneWidget);
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(rules.local, isEmpty);
    expect(find.text(tr('danmaku.block.empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
