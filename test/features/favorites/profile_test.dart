import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/application/profile.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/models_new/space/space_fav/data.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/pages/member_favorite/controller.dart';

import '../../fixtures/account.dart';

SpaceFavData _initial(String name, int id, {int count = 3}) =>
    SpaceFavData.fromJson({
      'name': name,
      'mediaListResponse': {
        'count': count,
        'list': [
          {'id': id, 'type': 11},
        ],
      },
    });

SpaceFavItemModel _row(int id, {int type = 11}) =>
    SpaceFavItemModel(id: id, type: type);

void main() {
  test('two profile columns never share cursors, duplicate reads, counts or deletes', () async {
    final requests = <(FolderSource, int, int)>[];
    final pending = {
      for (final source in FolderSource.values)
        source: Completer<LoadingState<ProfileFolderPage>>(),
    };
    final model = MemberFavoriteCtr(
      mid: 42,
      fetch: ({required mid, token}) async =>
          Success([_initial('created', 11), _initial('collected', 11)]),
      read: (source, mid, page, token) {
        requests.add((source, mid, page));
        return pending[source]!.future;
      },
    )..start();
    addTearDown(model.dispose);
    await model.pageRead.pending;
    final created = model.sections.first;
    final collected = model.sections.last;
    final first = created.next();
    expect(created.next(), same(first));
    final other = collected.next();
    expect(requests, [
      (FolderSource.created, 42, 2),
      (FolderSource.collected, 42, 2),
    ]);
    expect(created.busy, isTrue);
    final old = collected.rows.single;
    collected
      ..remove(old)
      ..remove(old);
    expect(collected.count, 2);
    expect(created.count, 3);
    pending[FolderSource.collected]!.complete(
      Success((rows: [_row(11), _row(11, type: 21), _row(20)], hasMore: false)),
    );
    await other;
    expect(created.busy, isTrue);
    expect(collected.rows.map((r) => (r.id, r.type)), [(11, 21), (20, 11)]);
    expect(collected.hasMore, isFalse);
    pending[FolderSource.created]!.complete(
      Success((rows: [_row(11), _row(18)], hasMore: true)),
    );
    await first;
    expect(created.rows.map((r) => r.id), [11, 18]);
    expect(created.busy, isFalse);
  });

  test('failed pages are explicitly retried, overlap is deduplicated and empty pages stop', () async {
    final pages = <int>[];
    final section = ProfileFolders(.created, 80, (_, _, page, _) async {
      pages.add(page);
      if (pages.length == 1) return const Failure('offline');
      if (pages.length == 2) throw StateError('offline');
      return Success((
        rows: page == 2 ? [_row(2), _row(2)] : <SpaceFavItemModel>[],
        hasMore: true,
      ));
    })..reset(_initial('folders', 1));
    addTearDown(section.close);
    for (var i = 0; i < 2; i++) {
      await section.next();
      expect(section.failed, isTrue);
      expect(section.rows.single.id, 1);
    }
    await section.next();
    expect(section.failed, isFalse);
    expect(section.rows.map((row) => row.id), [1, 2]);
    await section.next();
    await section.next();
    expect(section.hasMore, isFalse);
    expect(pages, [2, 2, 2, 3]);
  });

  test(
    'refresh, account switch and disposal invalidate outstanding profile reads',
    () async {
      final accounts = AccountSelection();
      final pending = <Completer<LoadingState<ProfileFolderPage>>>[];
      final tokens = <CancelToken>[];
      var revision = 0;
      final model = MemberFavoriteCtr(
        mid: 18,
        accounts: accounts,
        fetch: ({required mid, token}) async =>
            Success([_initial('only created', ++revision)]),
        read: (_, _, _, token) {
          tokens.add(token);
          final result = Completer<LoadingState<ProfileFolderPage>>();
          pending.add(result);
          return result.future;
        },
      )..start();
      addTearDown(model.dispose);
      await model.pageRead.pending;
      expect(model.loadingState.peek().data, hasLength(1));
      final section = model.sections.first;
      final original = section.rows.single;
      final first = section.next();
      await model.onRefresh();
      expect(tokens.first.isCancelled, isTrue);
      section.remove(original);
      expect(section.rows.single.id, 2);
      final second = section.next();
      accounts.apply({.main: fixtureAccount()}, hasLogin: true);
      await model.pageRead.pending;
      expect(tokens[1].isCancelled, isTrue);
      expect(section.rows.single.id, 3);
      final third = section.next();
      model.dispose();
      expect(tokens.last.isCancelled, isTrue);
      for (final request in pending) {
        request.complete(Success((rows: [_row(301)], hasMore: false)));
      }
      await Future.wait([first, second, third]);
      expect(section.rows.single.id, 3);
      accounts.apply({.main: fixtureAccount(31)}, hasLogin: true);
      expect(revision, 3);
    },
  );
}
