import 'package:collection/collection.dart';

import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/models_new/reply/picture.dart';
import 'package:pilinarafuture/models_new/reply/reply.dart';

typedef Json = Map<String, dynamic>;
typedef Decisions = Map<String, Json>;

final class ReplySample {
  static const goodsUrlPrefix = "https://gaoneng.bilibili.com/tetris";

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
    goodsUrlPrefix,
  );

  static bool _hasReport(Object? value) => value is String && value.isNotEmpty;

  static bool _goodsUrl(Object? url) =>
      url is String &&
      (url.contains(goodsUrlPrefix) || url.contains(_encodedGoodsPrefix));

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

  // The same reply can have different flags in two views. A cache hit needs
  // all review inputs, including information used only for the feedback log.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReplySample &&
          id == other.id &&
          oid == other.oid &&
          uid == other.uid &&
          text == other.text &&
          username == other.username &&
          avatar == other.avatar &&
          ctime == other.ctime &&
          level == other.level &&
          replyType == other.replyType &&
          rootId == other.rootId &&
          owner == other.owner &&
          pinned == other.pinned &&
          upLiked == other.upLiked &&
          upReplied == other.upReplied &&
          goods == other.goods &&
          nested == other.nested &&
          hasEmotes == other.hasEmotes &&
          const ListEquality<String>().equals(pictures, other.pictures) &&
          const SetEquality<String>().equals(mentions, other.mentions);

  @override
  int get hashCode => Object.hash(oid, id, uid, text);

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
