import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/logout.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/features/accounts/presentation/logout.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

LoginAccount login(String id, [Set<AccountType>? roles]) => LoginAccount(
  BiliCookieJar.fromJson({
    'DedeUserID': id,
    'bili_jct': 'test',
    'SESSDATA': 'fixture',
  }),
  null,
  null,
  roles,
  'fixture',
);

void main() {
  final store = AccountRecords();
  late Directory temp;
  late AccountSelection session;
  late AccountActions actions;
  late Future<void> Function(Account) onChange;
  final events = <Account>[];
  var resets = 0;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('pili-account-actions');
    Hive.init(temp.path);
    appStorage.regAdapter();
    await store.open();
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });
  setUp(() async {
    await store.clear();
    session = AccountSelection();
    events.clear();
    resets = 0;
    onChange = (account) async {
      events.add(account);
    };
    actions = AccountActions(
      records: store,
      selection: session,
      onMainChanged: (a) => onChange(a),
      activate: (_) async {},
      resetGuest: () async {
        resets++;
      },
    );
  });
  test(
    'an open picker cannot overwrite a change queued by another screen',
    () async {
      final first = login('33'), second = login('34');
      await actions.acceptLogin(first);
      await actions.acceptLogin(second);
      final revision = session.revision;
      final change = actions.assign({AccountType.main: first});
      final stale = actions.assign({
        AccountType.main: second,
      }, expectedRevision: revision);
      await expectLater(stale, throwsA(isA<StaleAccountSelection>()));
      await change;
      expect(session.main, same(first));
      expect(session.revision, revision + 1);
      expect(store.lookup('33')?.type, contains(AccountType.main));
    },
  );

  test('replacement preserves durable roles while temporary anonymity stays active', () async {
    final old = login('45', {AccountType.main, AccountType.heartbeat});
    await store.saveLogin(old);
    await actions.start();
    session.apply({AccountType.heartbeat: AnonymousAccount()}, hasLogin: true);
    final replacement = login('45');
    await actions.acceptLogin(replacement);
    expect(events.single, same(replacement));
    expect(session.heartbeat, isA<AnonymousAccount>());
    expect(session.anonymity.value, isTrue);
    expect(replacement.type, {AccountType.main, AccountType.heartbeat});
    expect(resets, 1);
    await actions.deleteAll([old]);
    expect(store.owns(replacement), isTrue);
    expect(session.main, same(replacement));
    await actions.acceptLogin(replacement);
    expect(replacement.type, hasLength(2));
    await actions.start();
    expect(session.heartbeat, same(replacement));
    expect(session.anonymity.value, isFalse);
  });
  test('writes follow intent order, and a rejected stale write cannot break the queue', () async {
    final first = login('1'), second = login('2');
    await actions.acceptLogin(first);
    await actions.acceptLogin(second);
    final chosen = {AccountType.main: first, AccountType.video: second};
    final one = actions.assign(chosen);
    chosen[AccountType.video] = first;
    final invalid = actions.assign({AccountType.main: login('2')});
    final last = actions.assign({AccountType.main: second});
    await Future.wait([one, expectLater(invalid, throwsStateError), last]);
    expect(session.main, same(second));
    expect(session.video, same(second));
    expect(first.type, isEmpty);
    final reopened = AccountSelection()..restore(store.values);
    expect(reopened.byUsage, session.byUsage);
  });
  test('expiry may re-enter actions while profile work is pending', () async {
    final user = login('7');
    await actions.acceptLogin(user);
    onChange = (account) async {
      events.add(account);
      if (account.isLogin) await actions.deleteAll([account]);
    };
    await actions
        .assign({AccountType.main: user, AccountType.video: user})
        .timeout(const Duration(seconds: 2));
    expect(store.isEmpty, isTrue);
    expect(session.main.isLogin, isFalse);
    expect(session.video.isLogin, isFalse);
    expect(events, [user, AnonymousAccount()]);
  });
  test('two simultaneous role edits and a late profile finish cannot restore the first user', () async {
    final a = login('11'), b = login('12');
    await actions.acceptLogin(a);
    await actions.acceptLogin(b);
    final pending = Completer<void>(), started = Completer<void>();
    onChange = (account) async {
      if (identical(account, a)) {
        started.complete();
        await pending.future;
      }
    };
    final old = actions.assign({AccountType.main: a});
    await started.future;
    await actions
        .assign({AccountType.main: b})
        .timeout(const Duration(seconds: 2));
    pending.complete();
    await old;
    expect(session.main, same(b));
    expect(a.type, isEmpty);
    expect(b.type, {AccountType.main});
  });
  test('logout ignores a replacement while revocation is pending and retries only failures', () async {
    final old = login('58'), replacement = login('58'), failure = login('67');
    await store.saveLogin(old);
    await store.saveLogin(failure);
    final gate = Completer<LoadingState<void>>();
    final attempts = <LoginAccount>[];
    final plan = LogoutSelection(
      [old, failure],
      owns: store.owns,
      remove: actions.deleteAll,
      logout: (account) async {
        attempts.add(account);
        if (identical(account, old)) return gate.future;
        if (attempts.length == 2) throw StateError('offline');
        return const Success(null);
      },
    );
    final pending = plan.submit(remote: true);
    expect(plan.submit(remote: true), same(pending));
    await store.saveLogin(replacement);
    gate.complete(const Success(null));
    await pending;
    expect(store.lookup('58'), same(replacement));
    expect(plan.remaining, [failure]);
    await plan.submit(remote: true);
    expect(attempts, [old, failure, failure]);
    expect(plan.remaining, isEmpty);
    expect(store.lookup('67'), isNull);
    expect(store.lookup('58'), same(replacement));
  });

  test(
    'the exit control follows actual store presence across role changes',
    () async {
      final changes = StreamIterator(store.watchPresence());
      addTearDown(changes.cancel);
      expect(await changes.moveNext(), isTrue);
      expect(changes.current, isFalse);
      await store.saveLogin(login('88'));
      await changes.moveNext();
      expect(changes.current, isTrue);
      await store.saveLogin(login('99'));
      await store.clear();
      await changes.moveNext();
      expect(changes.current, isFalse);
    },
  );

  test('a failed local write does not repeat server logout and a local-only action never revokes', () async {
    var writes = 0, requests = 0;
    final account = login('100');
    LogoutSelection make() => LogoutSelection(
      [account],
      owns: (_) => true,
      logout: (_) async {
        requests++;
        return const Success(null);
      },
      remove: (_) async {
        if (++writes == 1) throw StateError('disk');
      },
    );
    final plan = make();
    await expectLater(plan.submit(remote: true), throwsStateError);
    await plan.submit(remote: true);
    expect(plan.remaining, isEmpty);
    await make().submit(remote: false);
    expect((requests, writes), (1, 3));
  });

  testWidgets(
    'a partial logout stays open for retry, then only its own dialog closes',
    (tester) async {
      final first = login('1001'), second = login('2002');
      final gate = Completer<LoadingState<void>>();
      final calls = <int>[];
      final plan = LogoutSelection(
        [first, second],
        owns: (_) => true,
        remove: (_) async {},
        logout: (account) async {
          calls.add(account.mid);
          if (identical(account, second) && calls.length == 2) {
            return gate.future;
          }
          return const Success(null);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppDialog<void>(
                  context: context,
                  builder: (_) => LogoutConfirmation(selection: plan),
                ),
                child: const Text('choose'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('choose'));
      await tester.pumpAndSettle();
      final confirm = find.text(tr('pages.setting.view.text_36f33ada'));
      await tester.tap(confirm);
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      gate.complete(const Failure('network'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1001'), findsNothing);
      expect(find.textContaining('2002'), findsWidgets);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(calls, [1001, 2002, 2002]);
      expect(find.byType(LogoutConfirmation), findsNothing);
      expect(find.text('choose'), findsOneWidget);
    },
  );

  test('backup replaces existing role owners in one batch and preserves other roles', () async {
    final a = login('1', {AccountType.main, AccountType.video});
    await store.saveLogin(a);
    await actions.start();
    await actions.importJsonAccount({
      '2': login('2', {AccountType.main}).toJson(),
      '3': login('3', {AccountType.main}).toJson(),
    });
    expect(a.type, {AccountType.video});
    expect(store.lookup('2')!.type, isEmpty);
    expect(session.main.mid, 3);
    expect(session.video, same(a));
    expect(
      store.values.where((a) => a.type.contains(AccountType.main)),
      hasLength(1),
    );
    await actions.clear();
    expect(session.byUsage.every((a) => !a.isLogin), isTrue);
    expect(store.isEmpty, isTrue);
    expect(events.map((e) => e.mid), [3, 0]);
  });
}
