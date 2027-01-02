import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/presentation/editor.dart';
import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/models_new/account_myinfo/data.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  LoginAccount login() => LoginAccount(
    BiliCookieJar.fromJson({'DedeUserID': '42'}),
    null,
    null,
    null,
    'test',
  );
  final commands = <(ProfileType, String)>[];
  final cacheErrors = <Type>[];
  late AccountSelection selection;
  late AccountProfile profile;
  late ProfileEditor editor;
  late Completer<LoadingState<void>> pending;
  late AccountMyInfoData info;
  late bool writeFails;
  late int reads;

  void switchSession() {
    selection.apply({.main: login()}, hasLogin: true);
    profile.syncMainAccount();
  }

  setUp(() async {
    commands.clear();
    cacheErrors.clear();
    pending = Completer();
    writeFails = false;
    reads = 0;
    selection = AccountSelection()..apply({.main: login()}, hasLogin: true);
    info = const AccountMyInfoData(
      mid: 42,
      name: 'original',
      coins: 9,
      face: 'old',
    );
    profile = AccountProfile(
      accounts: selection,
      balances: CoinBalances(selection),
      read: () =>
          UserInfoData(mid: 42, uname: 'original', money: 9, face: 'old'),
      write: (_) async {
        if (writeFails) throw StateError('unavailable');
      },
      fetch: (_) async => throw UnimplementedError(),
      expire: (_) async => fail('expired'),
      onFailure: (_) => fail('failed'),
      onCacheFailure: cacheErrors.add,
    );
    editor = ProfileEditor(
      profile: profile,
      accounts: selection,
      read: () async {
        reads++;
        return Success(info);
      },
      save: (type, value) {
        commands.add((type, value));
        return pending.future;
      },
      avatarDelay: Duration.zero,
    )..start();
    await Future<void>.delayed(Duration.zero);
  });
  tearDown(() => editor.dispose());

  test(
    'deduplicates paid changes, retains the submitted value and charges once',
    () async {
      final original = editor.state.value.data;
      final result = editor.edit(.uname, 'submitted');
      expect(editor.busy.value, isTrue);
      expect((await editor.edit(.uname, 'draft')).isSuccess, isFalse);
      pending.complete(const Success(null));
      expect((await result).isSuccess, isTrue);
      expect(editor.busy.value, isFalse);
      expect(original.name, 'original');
      expect(editor.state.value.data.name, 'submitted');
      expect(profile.userInfo.value.uname, 'submitted');
      expect(profile.userInfo.value.money, 3);
      expect(editor.state.value.data.coins, 3);
      expect((await editor.edit(.uname, 'insufficient')).isSuccess, isFalse);
      expect(commands, [(ProfileType.uname, 'submitted')]);
    },
  );

  test(
    'a cache failure cannot turn an acknowledged change into a new submission',
    () async {
      writeFails = true;
      pending.complete(const Success(null));
      expect((await editor.edit(.uname, 'new')).isSuccess, isTrue);
      expect(profile.userInfo.value.uname, 'new');
      expect(cacheErrors, [StateError]);
      expect(commands, hasLength(1));
    },
  );

  test(
    'only the originating login and mounted editor accept results',
    () async {
      final delayed = editor.edit(.uname, 'earlier');
      switchSession();
      pending.complete(const Success(null));
      expect((await delayed).isSuccess, isFalse);
      expect(editor.state.value, isA<Failure>());
      expect(profile.userInfo.value.uname, 'original');
      expect(profile.userInfo.value.money, 9);
      expect((await editor.edit(.sign, 'wrong')).isSuccess, isFalse);
      expect(commands, hasLength(1));
    },
  );

  test(
    'acknowledged edits outlive the closed page without reviving its UI',
    () async {
      final delayed = editor.edit(.uname, 'later');
      editor.dispose();
      pending.complete(const Success(null));
      expect((await delayed).isSuccess, isFalse);
      expect(profile.userInfo.value.uname, 'later');
      expect(profile.userInfo.value.money, 3);
      expect(editor.state.value.data.name, 'original');
    },
  );

  test('a replaced session cancels the picker before upload', () async {
    var uploaded = false;
    final changed = await editor.avatar((active) async {
      expect(active(), isTrue);
      switchSession();
      if (active()) uploaded = true;
      return null;
    });
    expect(changed.isSuccess, isFalse);
    expect(uploaded, isFalse);
    expect(reads, 1);
  });

  test(
    'avatar cancellation and rejection never reload, success refreshes once',
    () async {
      expect((await editor.avatar((_) async => null)).isSuccess, isFalse);
      expect(
        (await editor.avatar((_) async => const Failure('rejected'))).isSuccess,
        isFalse,
      );
      expect(reads, 1);
      info = const AccountMyInfoData(mid: 42, face: 'new');
      expect(
        (await editor.avatar((_) async => const Success(null))).isSuccess,
        isTrue,
      );
      expect(profile.face.value, 'new');
      expect(reads, 2);
      expect(editor.state.value.data.canRename, isFalse);
    },
  );

  test(
    'unacknowledged edits preserve all fields and unlock the next action',
    () async {
      pending.complete(const Failure('invalid'));
      expect((await editor.edit(.sign, 'first')).isSuccess, isFalse);
      expect(editor.state.value.data.sign, isNull);
      pending = Completer()..complete(const Success(null));
      await editor.edit(.sex, '0');
      await editor.edit(.sign, 'second');
      await editor.edit(.birthday, '2001-02-03');
      final edited = editor.state.value.data;
      expect(edited.sex, 0);
      expect(edited.sign, 'second');
      expect(edited.birthday, '2001-02-03');
      expect(edited.coins, 9);
    },
  );
}
