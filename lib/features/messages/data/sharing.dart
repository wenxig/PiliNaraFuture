import 'dart:convert';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/messages/application/sharing.dart';
import 'package:pilinarafuture/features/people/domain/contact.dart';
import 'package:pilinarafuture/grpc/bilibili/im/type.pbenum.dart';
import 'package:pilinarafuture/grpc/im.dart';

final class PrivateShare implements ShareSource {
  PrivateShare(Map<Object?, Object?> content)
    : _card = jsonEncode(content),
      _type = content['source'] is String
          ? MsgType.EN_MSG_TYPE_COMMON_SHARE_CARD
          : MsgType.EN_MSG_TYPE_SHARE_V2;

  final _session = activeAccounts.captureMain();
  final String _card;
  final MsgType _type;

  @override
  bool get current => _session.current;

  @override
  Future<List<Contact>> recent() async {
    if (!current) return const [];
    final result = await ImGrpc.shareList(size: 5);
    return [
      if (result case Success(:final response))
        for (final item in response.sessionList)
          Contact(
            mid: item.talkerId.toInt(),
            name: item.talkerUname,
            avatar: item.talkerIcon,
          ),
    ];
  }

  @override
  Future<bool> card(int mid) => _send(mid, _type, _card);

  @override
  Future<bool> note(int mid, String message) =>
      _send(mid, MsgType.EN_MSG_TYPE_TEXT, jsonEncode({'content': message}));

  Future<bool> _send(int mid, MsgType type, String body) async {
    if (!current) return false;
    final res = await ImGrpc.sendMsg(
      senderUid: _session.account.mid,
      receiverId: mid,
      msgType: type,
      content: body,
    );
    return res.isSuccess;
  }
}
