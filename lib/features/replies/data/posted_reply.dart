import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

/// The post endpoint returns web field names, while reading and backup use
/// the gRPC model. Leave all nested maps on the original response untouched.
ReplyInfo postedReply(Map<String, dynamic> body) {
  if (body['rpid'] == null) throw const FormatException('Missing reply ID');
  final content = Map<String, dynamic>.from(body['content'] as Map)
    ..remove('members');
  if (content['emote'] case final Map<String, dynamic> emotes) {
    content['emotes'] = {
      for (final entry in emotes.entries)
        if (entry.value case final Map<String, dynamic> value)
          entry.key: {
            ...value,
            if (value['meta'] case {'size': final int size}) 'size': size,
          },
    };
  }
  final member = body['member'] as Map;
  final reply = ReplyInfo.create()
    ..mergeFromProto3Json({
      ...body,
      'id': body['rpid'],
      'content': content,
      'member': {
        ...member,
        'name': ?member['uname'],
        'face': ?member['avatar'],
        if (member['level_info'] case {'current_level': final level})
          'level': level,
        if (member['vip'] case final Map<String, dynamic> vip) ...{
          'vipStatus': ?vip['vipStatus'],
          'vipType': ?vip['vipType'],
        },
        if (member['official_verify'] case {'type': final type})
          'officialVerifyType': type,
      },
    }, ignoreUnknownFields: true);
  if (!reply.hasId() || reply.id <= 0) {
    throw const FormatException('Missing reply ID');
  }
  return reply;
}
