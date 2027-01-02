import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class RcmdVideoItemAppModel extends BaseRcmdVideoItemModel {
  int? get id => aid;
  String? talkBack;
  String? tname;
  int? canPlay;

  String? cardType;
  ThreePoint? threePoint;

  RcmdVideoItemAppModel.fromJson(Map<String, dynamic> json) {
    goto = json['card_goto'] as String?;
    param = safeToInt(json['param']);
    final args = json['player_args'];
    bvid = json['bvid'] as String?;
    aid = safeToInt(args?['aid']) ?? param ?? IdUtils.tryBv2av(bvid);
    if (goto == 'av' && aid != null) {
      if (bvid?.isNotEmpty != true) bvid = IdUtils.av2bv(aid!);
      param ??= aid;
    }
    cid = safeToInt(args?['cid']);
    cover = json['cover'] as String?;
    stat = RcmdStat.fromJson(json);
    // 改用player_args中的duration作为原始数据（秒数）
    duration = safeToInt(args?['duration']) ?? 0;
    title = json['title'] as String? ?? '';
    owner = RcmdOwner.fromJson(json, goto);
    rcmdReason = json['rcmd_reason'] as String?;
    if (rcmdReason == '竖屏') rcmdReason = null;
    //     json['bottom_rcmd_reason'] ??
    //     json['top_rcmd_reason'];
    if (rcmdReason != null && rcmdReason!.contains('赞')) {
      // 有时能在推荐原因里获得点赞数
      (stat as RcmdStat).like = NumUtils.parseNum(rcmdReason!);
    }
    // 由于app端api并不会直接返回与owner的关注状态
    // 所以借用推荐原因是否为“已关注”、“新关注”判别关注状态，从而与web端接口等效
    isFollowed = const {'已关注', '新关注'}.contains(rcmdReason);
    // 如果是，就无需再显示推荐原因，交由view统一处理即可
    if (isFollowed) rcmdReason = null;

    uri = json['uri'] as String?;
    talkBack = json['talk_back'] as String?;
    canPlay = safeToInt(json['can_play']);

    if (goto == 'bangumi') {
      pgcBadge = json['cover_right_text'] as String?;
    }

    cardType = json['card_type'] as String?;
    tname = json['args']?['tname'] as String?;
    final actions = json['three_point_v2'] as List<dynamic>?;
    if (actions != null) threePoint = ThreePoint.fromJson(actions);
    desc = json['desc'] as String?;
  }
}

class RcmdStat extends BaseStat {
  RcmdStat.fromJson(Map<String, dynamic> json) {
    view = NumUtils.parseNum(json["cover_left_text_1"] as String? ?? '');
    danmu = NumUtils.parseNum(json["cover_left_text_2"] as String? ?? '');
  }
}

class RcmdOwner extends BaseOwner {
  RcmdOwner.fromJson(Map<String, dynamic> json, String? goto) {
    name = goto == 'av'
        ? (json['args']?['up_name'] as String? ?? '')
        : (json['desc_button']?['text'] as String? ?? '');
    mid = safeToInt(json['args']?['up_id']) ?? 0;
  }
}

class ThreePoint {
  List<Reason>? dislikeReasons;
  List<Reason>? feedbacks;
  // int? watchLater;

  // 没有 three_point_v2 的稿件使用 App 推荐卡片的通用原因编号。
  ThreePoint.forArchive({String? ownerName, String? zoneName})
    : dislikeReasons = [
        if (ownerName != null && ownerName.isNotEmpty)
          Reason(4, 'UP主:$ownerName'),
        Reason(3, zoneName?.isNotEmpty == true ? '频道:$zoneName' : '当前视频所属频道'),
        const Reason(12, '此类内容过多'),
        const Reason(13, '推荐过'),
        const Reason(1, '这个内容'),
      ],
      feedbacks = const [
        Reason(1, '恐怖血腥'),
        Reason(2, '色情低俗'),
        Reason(3, '封面恶心'),
        Reason(4, '标题党/封面党'),
      ];

  ThreePoint.fromJson(List<dynamic> json) {
    for (final elem in json) {
      switch (elem['type']) {
        // case 'watch_later':
        //   watchLater = 1;
        //   break;
        case 'feedback':
          feedbacks = (elem['reasons'] as List?)
              ?.map((i) => Reason.fromJson(i as Map<String, dynamic>))
              .where(
                (reason) =>
                    reason.id != null && reason.name?.isNotEmpty == true,
              )
              .toList();
          break;
        case 'dislike':
          dislikeReasons = (elem['reasons'] as List?)
              ?.map((i) => Reason.fromJson(i as Map<String, dynamic>))
              .where(
                (reason) =>
                    reason.id != null && reason.name?.isNotEmpty == true,
              )
              .toList();
          break;
      }
    }
  }
}

class Reason {
  final int? id;
  final String? name;
  final String? toast;

  const Reason(this.id, this.name, [this.toast]);

  Reason.fromJson(Map<String, dynamic> json)
    : this(
        json['id'] as int?,
        json['name'] as String?,
        json['toast'] as String?,
      );
}
