import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

export 'package:pilinarafuture/models_new/reply/sample.dart';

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
  final names = KeywordPatterns.compile(Pref.banWordForReplyUpName);
  final keywords = KeywordPatterns.compile(Pref.banWordForReply);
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
    if (blockGoods &&
        (r.goods || r.text.contains(ReplySample.goodsUrlPrefix))) {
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
