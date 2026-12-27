import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/live_emote.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';
import 'package:pilinarafuture/pages/danmaku/danmaku_model.dart';
import 'package:pilinarafuture/utils/global_data.dart';

class DanmakuMsg {
  final String name;
  final String text;
  final Map<String, BaseEmote>? emots;
  final BaseEmote? uemote;
  final Owner? reply;
  final LiveDanmaku extra;
  final UinfoMedal? medalInfo;

  const DanmakuMsg({
    required this.name,
    required this.text,
    this.emots,
    this.uemote,
    this.reply,
    required this.extra,
    this.medalInfo,
  });

  Iterable<({int start, int end, BaseEmote image})> get images sync* {
    if (uemote case final image? when image.url.isNotEmpty) {
      yield (start: 0, end: text.length, image: image);
      return;
    }
    final inline = emots;
    if (inline == null || inline.isEmpty) return;
    final tokens = RegExp(inline.keys.map(RegExp.escape).join('|'));
    for (final match in tokens.allMatches(text)) {
      yield (start: match.start, end: match.end, image: inline[match[0]]!);
    }
  }

  factory DanmakuMsg.fromPrefetch(Map<String, dynamic> obj) {
    final user = obj['user'];
    BaseEmote? uemote;
    if ((obj['emoticon']?['emoticon_unique'] as String?)?.isNotEmpty == true) {
      uemote = BaseEmote.fromJson(obj['emoticon']);
    }
    final checkInfo = obj['check_info'];
    Owner? reply;
    if (obj['reply'] case final Map map) {
      final replyMid = map['reply_mid'];
      if (replyMid != null && replyMid != 0) {
        reply = Owner(
          mid: replyMid,
          name: map['reply_uname'],
        );
      }
    }
    return DanmakuMsg(
      name: user['base']['name'],
      text: obj['text'],
      emots: BaseEmote.parseMap(obj['emots']),
      uemote: uemote,
      reply: reply,
      extra: LiveDanmaku(
        id: obj['id_str'],
        mid: user['uid'],
        dmType: obj['dm_type'],
        ts: checkInfo['ts'],
        ct: checkInfo['ct'],
      ),
      medalInfo: GlobalData().showMedal
          ? UinfoMedal.lightMedal(user['medal'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'text': text,
    'emots': ?emots,
    'uemote': ?uemote?.toJson(),
    'reply': ?reply?.toJson(),
    'extra': extra.toJson(),
    'medal': ?medalInfo?.toJson(),
  };
}
