import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/server_status.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models_new/sponsor_block/user_info.dart';
import 'package:pilinarafuture/pages/sponsor_block/view.dart';
import 'package:pilinarafuture/pages/sponsor_block/widgets/segment_rule.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

const _first = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _other = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _good = UserInfo(viewCount: 385, minutesSaved: 70, segmentCount: 3);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadChineseStrings();
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
    addTearDown(Hive.close);
  });
  setUp(() async {
    await localBoxes.setting.clear();
  });

  test(
    'legacy layout, invalid data, new categories and per-row writes',
    () async {
      final defaults = prefs.segmentRules;
      expect(defaults, hasLength(SegmentType.values.length));
      expect(defaults.clear, throwsUnsupportedError);
      expect(prefs.read(K.blockTrack), isFalse);
      await prefs.write(K.blockTrack.to(true));
      expect(prefs.read(K.blockTrack), isTrue);
      expect(() => K.blockLimit.to(-1), throwsArgumentError);
      await localBoxes.setting.put('blockSettings', [1, -1]);
      expect(prefs.segmentRules, defaults);
      await prefs.write(
        K.blockSettings.to(
          List.filled(defaults.length + 1, SkipType.disable.index),
        ),
      );
      expect(
        prefs.segmentRules.map((e) => e.skip),
        everyElement(SkipType.skipOnce),
      );
      await prefs.write(K.blockSettings.to([SkipType.showOnly.index]));
      expect(prefs.segmentRules.first.skip, SkipType.showOnly);
      expect(
        prefs.segmentRules.last.skip,
        SegmentType.values.last.defaultSkipType,
      );
      await prefs.write(K.blockColor.to(['01AB23', '1', 'xyzxyz']));
      final current = prefs.segmentRules;
      expect(current.first.color, const Color(0xff01ab23));
      expect(current[1].color, current[1].type.color);
      expect(current[2].color, current[2].type.color);
      const ai = SegmentType.aigc;
      await prefs.setSegmentMode(ai, SkipType.alwaysSkip);
      expect(prefs.segmentRules[ai.index].skip, SkipType.showOnly);
      await prefs.setSegmentMode(ai, SkipType.disable);
      await prefs.setSegmentColor(ai, const Color(0xff000005));
      expect(prefs.stored(K.blockColor)![ai.index], '000005');
      expect(prefs.segmentRules.first, current.first);
      expect(prefs.segmentRules[ai.index].skip, SkipType.disable);
      await prefs.setSegmentColor(ai, null);
      expect(prefs.segmentRules[ai.index].color, ai.color);
    },
  );

  test('user info rejects partial, non-finite and negative replies', () {
    final json = <String, Object>{
      'viewCount': 5,
      'segmentCount': 3,
      'minutesSaved': 4,
    };
    expect(UserInfo.tryParse(json)!.minutesSaved, 4.0);
    for (final value in [
      null,
      'html',
      <String, dynamic>{},
      {...json, 'viewCount': -1},
      {...json, 'minutesSaved': double.nan},
      {...json, 'minutesSaved': -1},
    ]) {
      expect(UserInfo.tryParse(value), isNull);
    }
  });

  test(
    'A to B to A, identity changes and disposal suppress late diagnostics',
    () async {
      await prefs.write(K.blockUserID.to(_first));
      final health =
          <
            ({
              String server,
              CancelToken token,
              Completer<LoadingState<void>> done,
            })
          >[];
      final stats =
          <
            ({
              String server,
              String id,
              CancelToken token,
              Completer<LoadingState<UserInfo>> done,
            })
          >[];
      final status = SegmentStatus(
        settings: prefs,
        check: ({required server, required token}) {
          health.add((server: server, token: token, done: Completer()));
          return health.last.done.future;
        },
        statistics: ({required server, required userId, required token}) {
          stats.add((
            server: server,
            id: userId,
            token: token,
            done: Completer(),
          ));
          return stats.last.done.future;
        },
      );
      Future<void> idle() => Future<void>.delayed(Duration.zero);
      await idle();
      final a = health.single.server;
      expect(stats.single.id, _first);
      await prefs.write(K.blockUserID.to(_other));
      await idle();
      expect(stats.last.id, _other);
      expect(stats.first.token.isCancelled, isTrue);
      expect(health.single.token.isCancelled, isFalse);
      await prefs.write(K.blockServer.to('https://example.org/'));
      await idle();
      await prefs.remove(K.blockServer);
      await idle();
      expect(health.map((h) => h.server), [a, 'https://example.org', a]);
      expect(stats.map((s) => s.server), [a, a, 'https://example.org', a]);
      expect(health.take(2).every((e) => e.token.isCancelled), isTrue);
      health.last.done.complete(const Success(null));
      stats.last.done.complete(const Success(_good));
      for (final request in stats.take(3)) {
        request.done.complete(const Failure('stale'));
      }
      for (final request in health.take(2)) {
        request.done.completeError(StateError('stale'));
      }
      await idle();
      expect(status.healthy.value, isTrue);
      expect(status.user.value.data, same(_good));
      final pending = status.refreshUser();
      await idle();
      expect(status.user.value, isA<Loading>());
      expect(status.healthy.value, isTrue);
      status.dispose();
      expect(stats.last.token.isCancelled, isTrue);
      stats.last.done.complete(const Success(_good));
      await pending;
      await prefs.write(K.blockUserID.to(_first));
      await idle();
      expect(stats, hasLength(5));
      expect(status.user.value, isA<Loading>());
    },
  );

  testWidgets(
    'a fresh page creates one identity and observes a changed ID and a restored limit',
    (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: SponsorBlockPage(
            check: ({required server, required token}) async =>
                const Success(null),
            statistics:
                ({required server, required userId, required token}) async {
                  calls.add(userId);
                  return const Success(_good);
                },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls.single, prefs.stored(K.blockUserID));
      expect(calls.single, hasLength(32));
      expect(find.text('正常'), findsOneWidget);
      expect(find.textContaining('共节省 1小时10分钟'), findsOneWidget);
      await prefs.write(K.blockUserID.to(_other));
      await prefs.write(K.blockLimit.to(0.55));
      await tester.pumpAndSettle();
      expect(calls, hasLength(2));
      expect(calls.last, _other);
      expect(find.text('0.55s'), findsOneWidget);
      await tester.tap(find.text('最短片段时长'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '1..5');
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(find.text(tr('segments.invalidLength')), findsOneWidget);
      expect(prefs.read(K.blockLimit), 0.55);
      await tester.enterText(find.byType(TextFormField), '1.002');
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(prefs.read(K.blockLimit), 1.002);
      expect(find.text('1.002s'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'disabled full-video action can be re-enabled on a narrow phone',
    (tester) async {
      const type = SegmentType.aigc;
      await prefs.setSegmentMode(type, SkipType.disable);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SizedBox(
                width: 256,
                child: SingleChildScrollView(
                  child: SegmentRuleTile(rule: prefs.segmentRules[type.index]),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.textContaining('禁用', findRichText: true));
      await tester.pumpAndSettle();
      expect(find.text('总是跳过'), findsNothing);
      await tester.tap(find.text('仅显示'));
      await tester.pumpAndSettle();
      expect(prefs.segmentRules[type.index].skip, SkipType.showOnly);
    },
  );
}
