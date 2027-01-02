import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

const videoPolicy = (
  titles: 'spam',
  creators: '^blocked',
  zones: 'hide',
  minDuration: 30,
  minViews: 100,
  minLikePercent: 5,
  exemptFollowed: true,
  playableOnly: true,
  blocked: <int>{1, 2},
  allowed: <int, String>{2: 'allowed', 4: 'both'},
  hidden: <int, String>{3: 'hidden', 4: 'both'},
);
Map<String, dynamic> webCard(
  int id, {
  Object? mid,
  String title = 'normal',
  String creator = 'someone',
  String zone = 'zone',
  bool followed = false,
}) => {
  'id': id,
  'aid': id,
  'bvid': 'BV$id',
  'goto': 'av',
  'title': title,
  'duration': 30,
  'owner': <String, dynamic>{'name': creator, 'mid': mid ?? id},
  'stat': <String, dynamic>{'view': 100, 'like': 5, 'danmaku': 7},
  'is_followed': followed ? 1 : 0,
  'tname': zone,
};
Map<String, dynamic> appCard(int id, {Object? mid, String target = 'av'}) => {
  'param': id,
  'bvid': 'BV$id',
  'card_goto': target,
  'title': 'video$id',
  'can_play': 1,
  'player_args': <String, dynamic>{
    'aid': '$id',
    'duration': '30',
    'cid': id + 100,
  },
  'cover_left_text_1': '100',
  'cover_left_text_2': '7',
  'args': <String, dynamic>{
    'up_id': mid ?? id,
    'up_name': 'x',
    'tname': 'zone',
  },
};
RcmdVideoItemAppModel clip(int id, {String target = 'av'}) =>
    RcmdVideoItemAppModel.fromJson(appCard(id, target: target));
RcmdVideoItemModel video(int id, {int? mid}) =>
    RcmdVideoItemModel.fromJson(webCard(id, mid: mid));
LoginAccount feedAccount(int mid) => LoginAccount(
  BiliCookieJar.fromJson({'DedeUserID': '$mid'}),
  null,
  null,
  null,
  'test',
);
