import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/endpoint.dart';
import 'package:pilinarafuture/models/common/member/contribute_type.dart';
import 'package:pilinarafuture/models/common/member/web_ss_type.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';

void main() {
  test('profile, message and archive addresses retain their wire format', () {
    for (final type in ProfileType.values) {
      expect(type.updatePath, '/x/member/app/${type.name}/update');
    }
    expect(Api.danmakuSnapshot, '/x/v2/dm/web/history/seg.so');
    expect(Api.danmakuView, '/x/v2/dm/web/view');
    expect(
      Api.removeMsg,
      'https://api.vc.bilibili.com/session_svr/v1/session_svr/remove_session',
    );
    expect(
      Api.createTextDynamic,
      'https://api.vc.bilibili.com/dynamic_svr/v1/dynamic_svr/create',
    );
    expect(
      Api.delSysMsg,
      'https://message.bilibili.com/x/sys-msg/del_notify_list',
    );
    expect(
      Api.setTop,
      'https://api.vc.bilibili.com/session_svr/v1/session_svr/set_top',
    );
  });
  test('playback routes retain separate PGC and course fallbacks', () {
    expect(
      VideoType.values.map((t) => (t.api, t.fallbackApi, t.type, t.replyType)),
      [
        (Api.ugcUrl, Api.ugcUrl, 3, 1),
        (Api.ogvUrl, Api.pgcUrl, 4, 1),
        (Api.ogvUrl, Api.pugvUrl, 10, 33),
      ],
    );
  });
  test('member, review and search kinds select the existing interfaces', () {
    expect(ContributeType.values.map((v) => v.api), [
      Api.spaceArchive,
      Api.spaceChargingArchive,
      Api.spaceSeason,
      Api.spaceSeries,
      Api.spaceBangumi,
      Api.spaceComic,
    ]);
    expect(WebSsType.values.map((v) => v.api), [
      Api.seasonArchives,
      Api.seriesArchives,
    ]);
    expect(PgcReviewType.values.map((v) => v.api), [
      Api.pgcReviewL,
      Api.pgcReviewS,
    ]);
    expect(SearchType.all.api, Api.searchAll);
    expect(
      SearchType.values.skip(1).map((v) => v.api),
      everyElement(Api.searchByType),
    );
  });
}
