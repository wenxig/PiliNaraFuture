import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/pages/search/controller.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.historyWord = await Hive.openBox(
      'historyWord',
      bytes: Uint8List(0),
    );
    await localBoxes.setting.putAll({
      'enableHotKey': false,
      'enableSearchRcmd': false,
      'searchSuggestion': false,
      'recordSearchHistory': false,
    });
  });
  tearDownAll(Hive.close);

  testWidgets(
    'switching the effective search identity discards an earlier submission and retains its draft',
    (tester) async {
      final result = Completer<bool>();
      var visits = 0;
      final model = SearchInputModel(
        'draft',
        null,
        routeLink: (_) => result.future,
        showResults: (_, _) async {
          visits++;
          return true;
        },
      )..start();
      addTearDown(() => activeAccounts.restore([]));
      addTearDown(model.dispose);
      final submit = model.submit();
      activeAccounts.apply({
        .recommend: LoginAccount(
          BiliCookieJar.fromJson({'DedeUserID': '42'}),
          null,
          null,
        ),
      }, hasLogin: true);
      result.complete(false);
      await submit;
      expect(visits, 0);
      expect(model.controller.text, 'draft');
      expect(localBoxes.historyWord.isEmpty, isTrue);
    },
  );

  testWidgets('re-entering the same text cannot revive an earlier submission', (
    tester,
  ) async {
    final pending = <Completer<bool>>[];
    final visits = <(String, SearchOrigin)>[];
    final model = SearchInputModel(
      '4321',
      null,
      routeLink: (text) {
        final response = Completer<bool>();
        pending.add(response);
        return response.future;
      },
      showResults: (text, origin) async {
        visits.add((text, origin));
        return true;
      },
    )..start();
    addTearDown(model.dispose);
    expect(model.showUidBtn.value, isTrue);
    final old = model.submit();
    expect(model.submit(), same(old));
    model.clearInput();
    expect(model.clearInput(), isFalse);
    model.controller.text = '4321';
    model.onChange('4321');
    final latest = model.submit();
    expect(pending, hasLength(2));
    pending.first.complete(false);
    await old;
    expect(visits, isEmpty);
    pending.last.complete(false);
    await latest;
    expect(visits, [('4321', model.origin)]);
    expect(localBoxes.historyWord.isEmpty, isTrue);
  });

  testWidgets(
    'pages share the history preference while retaining independent text and tabs',
    (tester) async {
      SearchInputModel create(String name) {
        final model = SearchInputModel(
          name,
          null,
          routeLink: (_) async => false,
          showResults: (_, _) => null,
        )..start();
        addTearDown(model.dispose);
        return model;
      }

      final first = create('one');
      final second = create('two');
      first.origin.tab = 4;
      await second.toggleHistory();
      await tester.pump();
      expect(first.recordSearchHistory.peek(), isTrue);
      expect(second.recordSearchHistory.peek(), isTrue);
      expect(first.controller.text, 'one');
      expect(second.controller.text, 'two');
      expect(second.origin.tab, 0);
      first.dispose();
      await second.toggleHistory();
      await tester.pump();
      expect(first.recordSearchHistory.peek(), isTrue);
      expect(second.recordSearchHistory.peek(), isFalse);
    },
  );
}
