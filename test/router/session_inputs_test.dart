import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/models/common/member/web_ss_type.dart';
import 'package:pilinarafuture/pages/webview/view.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/session_route.dart';
import 'package:pilinarafuture/routes/_session/audio/input.dart';
import 'package:pilinarafuture/routes/_session/audio/page.dart';
import 'package:pilinarafuture/routes/_session/bar-setting/page.dart';
import 'package:pilinarafuture/routes/_session/bubble/input.dart';
import 'package:pilinarafuture/routes/_session/bubble/page.dart';
import 'package:pilinarafuture/routes/_session/dlna/page.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';
import 'package:pilinarafuture/routes/_session/fav-search/page.dart';
import 'package:pilinarafuture/routes/_session/follow-search/page.dart';
import 'package:pilinarafuture/routes/_session/followed/input.dart';
import 'package:pilinarafuture/routes/_session/followed/page.dart';
import 'package:pilinarafuture/routes/_session/later-search/input.dart';
import 'package:pilinarafuture/routes/_session/later-search/page.dart';
import 'package:pilinarafuture/routes/_session/member-guard/input.dart';
import 'package:pilinarafuture/routes/_session/member-guard/page.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/input.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/page.dart';
import 'package:pilinarafuture/routes/_session/reply-thread/input.dart';
import 'package:pilinarafuture/routes/_session/reply-thread/page.dart';
import 'package:pilinarafuture/routes/_session/same-following/input.dart';
import 'package:pilinarafuture/routes/_session/same-following/page.dart';
import 'package:pilinarafuture/routes/_session/ss-web/input.dart';
import 'package:pilinarafuture/routes/_session/ss-web/page.dart';
import 'package:pilinarafuture/routes/_session/sub-detail/input.dart';
import 'package:pilinarafuture/routes/_session/sub-detail/page.dart';
import 'package:pilinarafuture/routes/_session/upower-rank/input.dart';
import 'package:pilinarafuture/routes/_session/upower-rank/page.dart';
import 'package:pilinarafuture/routes/_session/video-web/input.dart';
import 'package:pilinarafuture/routes/_session/video-web/page.dart';
import 'package:pilinarafuture/routes/_session/webview/page.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/page.dart';
import 'package:pilinarafuture/settings/bar_order.dart';
import 'package:pilinarafuture/settings/settings.dart';

void main() {
  test('a discussion visit never serializes identifiers or the source URI', () {
    final requested = ThreadInput.link(
      oid: 7,
      type: 14,
      rootId: Int64.MAX_VALUE,
      rpId: Int64.ONE,
      uri: Uri.parse('https://example.org/private'),
    );
    final entry = threadTarget(requested).input;
    expect(entry.params, isEmpty);
    expect(locationOf(entry), isNull);
    expect(replyThread(entry).input, same(requested));
    expect(
      () => replyThread(
        const RouteInput(RouteId.replyThread, arguments: 'private'),
      ),
      throwsFormatException,
    );
  });

  test(
    'audio captures a private playlist and never shares the source list',
    () {
      final parts = [1, 2];
      final request = AudioRequest(
        oid: 14,
        itemType: 1,
        subId: parts,
        from: PlaylistSource.UP_ARCHIVE,
        heroTag: 'audio',
        audioUrl: 'https://example.org/media',
      );
      parts.clear();
      final route = audioTarget(request);
      expect(locationOf(route.input), isNull);
      expect(audio(route.input).input.subId, [1, 2]);
      expect(request.subId.clear, throwsUnsupportedError);
      expect(
        AudioRequest(
          oid: 21,
          itemType: 1,
          from: PlaylistSource.UP_ARCHIVE,
          heroTag: 'other',
        ).subId,
        [21],
      );
      expect(bubble(bubbleTarget('42').input).input, '42');
    },
  );

  test(
    'member destinations carry the owner and selected archive independently',
    () {
      const member = (mid: 10, name: 'A');
      const ranking = (mid: 15, name: 'B', count: null);
      final first = followedTarget(member);
      final second = sameFollowingTarget(member);
      expect(followed(first.input).input, member);
      expect(sameFollowing(second.input).input, member);
      expect(() => followed(second.input), throwsFormatException);
      expect(memberGuard(memberGuardTarget(ranking).input).input, ranking);
      expect(upowerRank(upowerRankTarget(ranking).input).input, ranking);
      final video = videoWeb(videoWebTarget(member).input);
      final series = ssWeb(
        ssWebTarget((mid: '99', name: 'A', id: 10, type: WebSsType.series))
            .input,
      );
      expect(video.input.mid, 10);
      expect(series.input.mid, '99');
      expect(series.input.type, WebSsType.series);
      final sub = subDetail(
        subDetailTarget((id: 5, heroTag: null, subInfo: null)).input,
      );
      expect(sub.input.id, 5);
      expect(sub.input.subInfo, isNull);
    },
  );

  test('private destinations carry typed data without addressable fields', () {
    const data = (
      talkerId: 21,
      name: 'private',
      face: 'avatar',
      mid: 4,
      isLive: false,
    );
    final target = whisperDetailTarget(data);
    expect(target.input.params, isEmpty);
    expect(locationOf(target.input), isNull);
    expect(whisperDetail(target.input).input, data);
    final other = whisperDetailTarget((
      talkerId: 22,
      name: 'other',
      face: null,
      mid: null,
      isLive: true,
    ));
    expect(whisperDetail(other.input).input.mid, isNull);
    expect(whisperDetail(target.input).input.mid, 4);
    expect(() => laterSearchTarget.read(other.input), throwsFormatException);
    expect(
      () => whisperDetailTarget.read(
        const RouteInput(RouteId.whisperDetail, arguments: 'private'),
      ),
      throwsA(
        isA<FormatException>().having(
          (e) => e.toString(),
          'description',
          isNot(contains('private')),
        ),
      ),
    );
    expect(
      () => const SessionRoute<int, void>(RouteId.member)(5),
      throwsArgumentError,
    );
  });

  test('search scope and liked card details preserve optional values', () {
    const folder = (
      type: 0,
      mediaId: 989,
      title: 'books',
      isOwner: false,
      count: 14,
    );
    final fav = favSearch(favSearchTarget(folder).input);
    final later = laterSearch(laterSearchTarget((mid: 15, count: 0)).input);
    final likes = msgLikeDetail(
      msgLikeDetailTarget((cardId: '123', uri: null, counts: 2)).input,
    );
    expect(fav.input, folder);
    expect(later.input, (mid: 15, count: 0));
    expect(likes.input.uri, isNull);
    expect(likes.input.counts, 2);
  });

  test('browser sessions capture their own URL, UA and navigation choices', () {
    final params = {'url': 'https://example.org/a', 'uaType': 'pc'};
    final options = {'inApp': true, 'off': true};
    final first = webview(
      RouteInput(RouteId.webview, params: params, arguments: options),
    );
    params
      ..clear()
      ..['url'] = 'https://example.org/b';
    options.clear();
    final second = webview(RouteInput(RouteId.webview, params: params));
    expect(first.standalone, isTrue);
    expect(first.url, 'https://example.org/a');
    expect(first.uaType, 'pc');
    expect(first.inApp && first.off, isTrue);
    expect(second.url, 'https://example.org/b');
    expect(second.uaType, isNull);
    expect(second.inApp || second.off, isFalse);
    expect(
      const WebviewPage(url: 'https://example.org/note').standalone,
      isFalse,
    );
  });
  test('cast targets and follow searches retain the original input', () {
    final cast = dlna(
      const RouteInput(
        RouteId.dlna,
        params: {'url': 'https://example.org/video', 'title': 'Example'},
      ),
    );
    final search = followSearch(
      const RouteInput(RouteId.followSearch, arguments: 456),
    );
    expect(cast.url, 'https://example.org/video');
    expect(cast.title, 'Example');
    expect(search.mid, 456);
  });
  test(
    'each reorder editor pairs its options with the matching settings key',
    () {
      for (final (layout, key) in [
        (BarLayout.tabs, K.tabBarSort),
        (BarLayout.navigation, K.navBarSort),
      ]) {
        final editor = barSetting(
          RouteInput(RouteId.barSetting, arguments: layout),
        );
        expect(editor.layout.setting, same(key));
        final indices = editor.layout.options.map((option) => option.index);
        expect(indices, isNotEmpty);
        expect(indices.toSet(), hasLength(indices.length));
      }
    },
  );
}
