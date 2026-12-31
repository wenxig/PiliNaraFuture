import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/models_new/reply/reply.dart';
import 'package:pilinarafuture/models_new/reply/picture.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

typedef Json = Map<String, dynamic>;

class ReplySample {
  final String id, oid, uid, username, avatar, text;
  final List<String> pictures;
  final int? ctime, level, replyType;
  final String? rootId;
  final bool owner, pinned, upLiked, upReplied, goods, nested, hasEmotes;
  final Set<String> mentions;
  const ReplySample(
    this.id,
    this.oid,
    this.uid,
    this.username,
    this.avatar,
    this.text,
    this.pictures, {
    this.ctime,
    this.level,
    this.replyType,
    this.rootId,
    this.owner = false,
    this.pinned = false,
    this.upLiked = false,
    this.upReplied = false,
    this.goods = false,
    this.nested = false,
    this.hasEmotes = false,
    this.mentions = const {},
  });
  static final _encodedGoodsPrefix = Uri.encodeComponent(
    Constants.goodsUrlPrefix,
  );

  static bool _hasReport(Object? value) => value is String && value.isNotEmpty;

  static bool _goodsUrl(Object? url) =>
      url is String &&
      (url.contains(Constants.goodsUrlPrefix) ||
          url.contains(_encodedGoodsPrefix));

  factory ReplySample.grpc(ReplyInfo r, {int? upMid}) => ReplySample(
    '${r.id}',
    '${r.oid}',
    '${r.mid}',
    r.member.name,
    r.member.face,
    r.content.message,
    [for (final p in r.content.pictures) p.imgSrc],
    ctime: r.ctime.toInt(),
    replyType: r.type.toInt(),
    rootId: r.root.isZero ? null : '${r.root}',
    level: r.member.level.toInt(),
    owner: upMid != null && upMid > 0 && r.mid.toInt() == upMid,
    pinned: r.replyControl.isUpTop,
    upLiked: r.replyControl.upLike,
    upReplied: r.replyControl.upReply,
    goods: r.content.urls.entries.any((entry) {
      final url = entry.value;
      final extra = url.extra;
      return _goodsUrl(entry.key) ||
          _goodsUrl(url.appUrlSchema) ||
          _goodsUrl(url.pcUrl) ||
          extra.goodsCmControl.toInt() == 1 ||
          extra.hasGoodsItemId() ||
          extra.hasGoodsPrefetchedCache() ||
          extra.goodsClickReport.isNotEmpty ||
          extra.goodsExposureReport.isNotEmpty;
    }),
    nested: r.root != r.parent,
    hasEmotes: r.content.emotes.isNotEmpty,
    mentions: r.content.atNameToMid.keys.toSet(),
  );
  factory ReplySample.http(
    ReplyItemModel r, {
    int? upMid,
    bool pinned = false,
  }) => ReplySample(
    r.rpidStr ?? '${r.rpid}',
    r.oidStr ?? '${r.oid}',
    r.midStr ?? '${r.mid}',
    r.member?.uname ?? '',
    r.member?.avatar ?? '',
    r.content?.message ?? '',
    [for (final p in r.content?.pictures ?? const <ReplyPicture>[]) ?p.imgSrc],
    ctime: r.ctime,
    replyType: r.type,
    rootId: r.rootStr ?? r.root?.toString(),
    level: r.member?.levelInfo?.currentLevel,
    owner:
        upMid != null &&
        upMid > 0 &&
        (r.mid ?? int.tryParse(r.midStr ?? '')) == upMid,
    pinned: pinned,
    upLiked: r.upAction?.like == true,
    upReplied: r.upAction?.reply == true,
    goods:
        r.content?.jumpUrl?.entries.any((entry) {
          if (_goodsUrl(entry.key)) return true;
          final u = entry.value;
          if (u is! Map) return false;
          if (_goodsUrl(u['app_url_schema']) || _goodsUrl(u['pc_url'])) {
            return true;
          }
          if (u['extra'] is! Map) return false;
          final extra = u['extra'] as Map;
          return extra['goods_cm_control'] == 1 ||
              extra['goods_cm_control'] == '1' ||
              _hasReport(extra['goods_click_report']) ||
              _hasReport(extra['goods_exposure_report']) ||
              extra.containsKey('goods_item_id') ||
              extra.containsKey('goods_prefetched_cache');
        }) ??
        false,
    nested: r.root != r.parent,
    hasEmotes: r.content?.hasEmotes ?? false,
    mentions: {
      for (final m in r.content?.members ?? const [])
        if (m is Map && m['uname'] is String) m['uname'] as String,
    },
  );
  Json toJson() => {
    'rpid': id,
    'oid': oid,
    'mid': uid,
    'username': username,
    'avatar': avatar,
    'text': text,
    'pictures': pictures,
    'ctime': ctime,
    'level': level,
    'replyType': replyType,
    'rootId': rootId,
    'owner': owner,
    'pinned': pinned,
    'upLiked': upLiked,
    'upReplied': upReplied,
    'goods': goods,
    'nested': nested,
    'hasEmotes': hasEmotes,
    'mentions': mentions.toList(),
  };
}

enum ReplyRule {
  baseline(false, '早于时间基线'),
  blocked(true, '评论屏蔽用户'),
  whitelist(false, '评论白名单'),
  blacklist(true, '全局黑名单'),
  mentions(true, '命中 @ 屏蔽规则'),
  goods(true, '带货评论'),
  owner(false, 'UP 主自己的评论'),
  pinned(false, '置顶评论'),
  liked(false, 'UP 主点赞'),
  replied(false, 'UP 主参与回复'),
  level(true, '低于评论等级要求'),
  keyword(true, '命中评论关键词'),
  intro(true, '评论复制简介');

  const ReplyRule(this.filtered, this.reason);
  final bool filtered;
  final String reason;
}

/// 同一份设置供分页预筛与可见评论的最终判定使用。
class ReplyRules {
  final blocked = people.hiddenReplies;
  final whitelist = people.allowed;
  final blacklist = people.blocked;
  final names = Pref.compileBanWord(Pref.banWordForReplyUpName);
  final keywords = Pref.compileBanWord(Pref.banWordForReply);
  final minLevel = Pref.replyMinLevel;
  final keepOwner = Pref.keepUpOwnerReply,
      keepPinned = Pref.keepUpTopReply,
      keepLiked = Pref.keepUpLikeReply,
      keepReplied = Pref.keepUpReplyReply;
  final blockGoods = Pref.antiGoodsReply,
      blockOnlyMentions = Pref.blockAtOnlyReply,
      blockIntro = Pref.filterIntro;
  final mentionLimit = Pref.blockReplyAtCount;

  ReplyRule? match(ReplySample r, {String? intro}) {
    final mid = int.tryParse(r.uid);
    if (blocked.containsKey(mid)) return ReplyRule.blocked;
    // 简介复制原先在分页之后处理，对白名单和 UP 主保留项同样生效。
    if (blockIntro &&
        intro != null &&
        intro.isNotEmpty &&
        r.text.trim() == intro) {
      return ReplyRule.intro;
    }
    if (whitelist.containsKey(mid)) return ReplyRule.whitelist;
    if (blacklist.contains(mid)) return ReplyRule.blacklist;
    if (mentionLimit != null && r.mentions.length >= mentionLimit! ||
        blockOnlyMentions && _onlyMentions(r)) {
      return ReplyRule.mentions;
    }
    if (blockGoods && (r.goods || r.text.contains(Constants.goodsUrlPrefix))) {
      return ReplyRule.goods;
    }
    if (keepOwner && r.owner) return ReplyRule.owner;
    if (keepPinned && r.pinned) return ReplyRule.pinned;
    if (keepLiked && r.upLiked) return ReplyRule.liked;
    if (keepReplied && r.upReplied) return ReplyRule.replied;
    if (r.level != null && r.level! < minLevel) return ReplyRule.level;
    if (keywords.hasMatch(r.text) ||
        (r.username.isNotEmpty && names.hasMatch(r.username))) {
      return ReplyRule.keyword;
    }
    return null;
  }

  static bool _onlyMentions(ReplySample reply) {
    final mentions = reply.mentions;
    if (mentions.isEmpty) return false;
    if (reply.hasEmotes || reply.pictures.isNotEmpty) return false;

    final message = reply.text;
    final length = message.length;

    int i = 0;

    if (reply.nested) {
      i = message.indexOf(':') + 1;
      if (i <= 0) return false;
    }

    var hasAt = false;
    while (i < length) {
      var c = message.codeUnitAt(i);

      if (c case 0x20 /* ` ` */ || 0x0A /* `\n` */ ) {
        i++;
        continue;
      }

      if (c != 0x40 /* `@` */ ) return false;

      i++;
      final nameStart = i;

      while (i < length) {
        c = message.codeUnitAt(i);
        if (c case 0x20 || 0x40 || 0x0A) {
          break;
        }
        i++;
      }

      if (i == nameStart) return false;
      final name = message.substring(nameStart, i);
      if (!mentions.contains(name)) return false;

      hasAt = true;
    }

    return hasAt;
  }
}
