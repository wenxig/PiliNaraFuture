import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/models_new/space_setting/data.dart';
import 'package:pilinarafuture/pages/space_setting/controller.dart';

import '../../fixtures/account.dart';

SpaceSettingData _data() => SpaceSettingData.fromJson({
  'privacy': {'disable_following': 0, 'fav_video': 1, 'close_space_medal': 1},
});

void main() {
  late AccountSelection accounts;
  late SpaceSettingController controller;
  late List<Map<String, int?>> saved;

  setUp(() async {
    saved = [];
    accounts = AccountSelection()
      ..apply({.main: fixtureAccount()}, hasLogin: true);
    controller = SpaceSettingController(
      accounts: accounts,
      fetch: () async => Success(_data()),
      save: (values) async {
        saved.add(values);
        return const Success(null);
      },
    )..start();
    await controller.pageRead.pending;
  });
  tearDown(() => controller.dispose());

  test('reversed toggles, untouched nulls and independent roles commit one full snapshot', () {
    final draft = controller.loadingState.peek().data!;
    final fields = draft.privacy.fields;
    final following = fields.singleWhere((e) => e.key == 'disable_following');
    final public = fields.first;
    draft
      ..change(following, false)
      ..change(public, false);
    expect(draft.visible(following), isFalse);
    expect(following.boolVal, isTrue);
    accounts.apply({.video: fixtureAccount(70)}, hasLogin: true);
    controller
      ..dispose()
      ..dispose();
    expect(saved.single.keys, orderedEquals(fields.map((f) => f.key)));
    expect(saved.single.length, 15);
    expect(saved.single['disable_following'], 1);
    expect(saved.single['fav_video'], 0);
    expect(saved.single['close_space_medal'], 1);
    expect(saved.single['disable_show_school'], isNull);
  });

  test(
    'returning to initial values including unset fields sends no update',
    () {
      final draft = controller.loadingState.peek().data!;
      for (final field in draft.privacy.fields) {
        draft
          ..change(field, !field.boolVal)
          ..change(field, field.boolVal);
      }
      controller.dispose();
      expect(saved, isEmpty);
    },
  );

  test('a fresh sign-in invalidates both dirty drafts and pending reads even for the same uid', () async {
    final original = accounts.main;
    final pending = Completer<LoadingState<SpaceSettingData>>();
    final old = SpaceSettingController(
      accounts: accounts,
      fetch: () => pending.future,
    )..start();
    addTearDown(old.dispose);
    final draft = controller.loadingState.peek().data!;
    draft.change(draft.privacy.fields.first, false);
    accounts
      ..apply({.main: fixtureAccount()}, hasLogin: true)
      ..apply({.main: original}, hasLogin: true);
    pending.complete(Success(_data()));
    await old.pageRead.pending;
    expect(old.loadingState.peek(), isA<Loading>());
    controller.dispose();
    expect(saved, isEmpty);
  });

  test('failed save belongs to the originating editor only and is never retried implicitly', () async {
    final draft = controller.loadingState.peek().data!;
    draft.change(draft.privacy.fields.first, false);
    final pending = Completer<LoadingState<void>>();
    final first = draft.finish((_) => pending.future);
    expect(await draft.finish((_) => throw StateError('duplicate')), isNull);
    accounts.apply({.main: fixtureAccount(80)}, hasLogin: true);
    pending.complete(const Failure('offline'));
    expect(await first, isNull);
    expect(saved, isEmpty);
  });
}
