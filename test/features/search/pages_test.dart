import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/search/presentation/session.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

class _Read
    extends SearchPanelController<SearchVideoData, SearchVideoItemModel> {
  _Read(SearchResultController owner)
    : super(session: owner, searchType: .video);
  final requests =
      <
        ({CancelToken token, Completer<LoadingState<SearchVideoData>> response})
      >[];

  @override
  Future<LoadingState<SearchVideoData>> customGetData() {
    final record = (
      token: pageRead.token!,
      response: Completer<LoadingState<SearchVideoData>>(),
    );
    requests.add(record);
    return record.response.future;
  }
}

void main() {
  final rules = UserVisibility(blocked: {1, 2}, allowed: (mid) => mid == 2);
  test(
    'all filtered response types retain original occupancy and normalize ids',
    () {
      final blocked = <String, dynamic>{'mid': '1', 'uid': '1'};
      final allowed = <String, dynamic>{
        'mid': '2',
        'uid': '2',
        'title': 'yes',
        'duration': '00:12',
      };
      List<SearchNumData<Object?>> decode(List<Map<String, dynamic>> rows) {
        final data = <String, dynamic>{'result': rows};
        return [
          SearchVideoData.fromJson(data, visibility: rules),
          SearchUserData.fromJson(data, visibility: rules),
          SearchArticleData.fromJson(data, visibility: rules),
          SearchLiveData.fromJson(data, visibility: rules),
          SearchVideoData.fromSearchAll(
            {
              'result': [
                {'result_type': 'video', 'data': rows},
                {'result_type': 'bili_user', 'data': rows},
              ],
            },
            visibility: rules,
            liveOrigin: 'https://live.bilibili.com',
          ),
        ];
      }

      for (final page in decode([])) {
        expect(page.hasSourceRows, isFalse);
        expect(page.list, isEmpty);
      }
      for (final page in decode([blocked])) {
        expect(page.hasSourceRows, isTrue);
        expect(page.list, isEmpty);
      }
      final pages = decode([blocked, allowed]);
      for (final page in pages) {
        expect(page.list, hasLength(1));
      }
      expect((pages.first as SearchVideoData).list!.single.owner.mid, 2);
      expect((pages.last as SearchVideoData).searchUser, isNull);
      expect((pages[3] as SearchLiveData).list!.single.uid, 2);
    },
  );

  test(
    'one reload per effective search account and no late A to B to A write',
    () async {
      LoginAccount login(String id) =>
          LoginAccount(BiliCookieJar.fromJson({'DedeUserID': id}), null, null);
      final one = login('1');
      final two = login('2');
      activeAccounts.apply({
        .heartbeat: one,
        .recommend: one,
        .main: one,
      }, hasLogin: true);
      addTearDown(() => activeAccounts.restore([]));
      final session = SearchResultController('test')..start();
      addTearDown(session.dispose);
      final model = _Read(session)..start();
      addTearDown(model.dispose);
      final first = model.pageRead.pending!;
      activeAccounts.apply({.video: two, .main: two}, hasLogin: true);
      expect(model.requests, hasLength(1));
      activeAccounts.apply({.recommend: two}, hasLogin: true);
      final second = model.pageRead.pending!;
      activeAccounts.apply({.recommend: one}, hasLogin: true);
      expect(model.requests, hasLength(3));
      for (final request in model.requests.take(2)) {
        expect(request.token.isCancelled, isTrue);
        request.response.complete(
          Success(SearchVideoData(numResults: 77, list: [])),
        );
      }
      await Future.wait([first, second]);
      expect(session.countOf(.video), -1);
      model.requests.last.response.complete(
        Success(SearchVideoData(numResults: 9, list: [])),
      );
      await model.pageRead.pending;
      expect(session.countOf(.video), 9);
      activeAccounts.apply({
        .heartbeat: AnonymousAccount(),
        .recommend: two,
      }, hasLogin: true);
      expect(session.countOf(.video), -1);
      expect(model.requests, hasLength(4));
      activeAccounts.apply({.recommend: one}, hasLogin: true);
      expect(model.requests, hasLength(4));
      activeAccounts.apply({.heartbeat: one, .recommend: two}, hasLogin: true);
      expect(model.requests, hasLength(5));
      model.dispose();
      expect(model.requests.last.token.isCancelled, isTrue);
      activeAccounts.restore([]);
      expect(model.requests, hasLength(5));
      for (final request in model.requests.skip(3)) {
        request.response.complete(const Failure('late'));
      }
    },
  );
}
