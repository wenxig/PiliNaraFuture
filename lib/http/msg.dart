import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models_new/msg/im_user_infos/datum.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/data.dart';
import 'package:pilinarafuture/models_new/msg/msg_dnd/uid_setting.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/data.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/data.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/data.dart';
import 'package:pilinarafuture/models_new/msg/msg_sys/data.dart';
import 'package:pilinarafuture/models_new/msg/session_ss/data.dart';
import 'package:pilinarafuture/models_new/msgfeed_unread/data.dart';
import 'package:pilinarafuture/models_new/single_unread/data.dart';
import 'package:pilinarafuture/models_new/upload_bfs/data.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

abstract final class MsgHttp {
  static Future<LoadingState<MsgReplyData>> msgFeedReplyMe({
    int? cursor,
    int? cursorTime,
  }) async {
    final res = await biliHttp.get(
      Api.msgFeedReply,
      queryParameters: {
        'id': ?cursor,
        'reply_time': ?cursorTime,
        'platform': 'web',
        'mobi_app': 'web',
        'build': 0,
        'web_location': 333.40164,
      },
    );
    return res.payload(MsgReplyData.fromJson);
  }

  static Future<LoadingState<MsgAtData>> msgFeedAtMe({
    int? cursor,
    int? cursorTime,
  }) async {
    final res = await biliHttp.get(
      Api.msgFeedAt,
      queryParameters: {
        'id': ?cursor,
        'at_time': ?cursorTime,
        'platform': 'web',
        'mobi_app': 'web',
        'build': 0,
        'web_location': 333.40164,
      },
    );
    return res.payload(MsgAtData.fromJson);
  }

  static Future<LoadingState<MsgLikeData>> msgFeedLikeMe({
    int? cursor,
    int? cursorTime,
  }) async {
    final res = await biliHttp.get(
      Api.msgFeedLike,
      queryParameters: {
        'id': ?cursor,
        'like_time': ?cursorTime,
        'platform': 'web',
        'mobi_app': 'web',
        'build': 0,
        'web_location': 333.40164,
      },
    );
    return res.payload(MsgLikeData.fromJson);
  }

  static Future<LoadingState<MsgLikeDetailData>> msgLikeDetail({
    required Object cardId,
    required int pn,
    Object lastMid = 0,
  }) async {
    final res = await biliHttp.get(
      Api.msgLikeDetail,
      queryParameters: {
        'card_id': cardId,
        'pn': pn,
        'last_mid': lastMid,
        'platform': 'web',
        'build': 0,
        'mobi_app': 'web',
        'web_location': 333.40164,
      },
    );
    return res.payload(MsgLikeDetailData.fromJson);
  }

  static Future<LoadingState<List<MsgSysItem>?>> msgFeedNotify({
    int? cursor,
    int pageSize = 20,
  }) async {
    final res = await biliHttp.get(
      Api.msgSysNotify,
      queryParameters: {
        'cursor': ?cursor,
        'page_size': pageSize,
        'mobi_app': 'web',
        'build': 0,
        'web_location': 333.40164,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data'] as List?)
          ?.map((e) => MsgSysItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<void>> msgSysUpdateCursor(int cursor) async {
    String csrf = activeAccounts.main.csrf;
    final res = await biliHttp.get(
      Api.msgSysUpdateCursor,
      queryParameters: {
        'csrf': csrf,
        'cursor': cursor,
      },
    );
    return res.acknowledge();
  }

  static Future<LoadingState<Map<String, dynamic>>> uploadImage({
    required String path,
    required String bucket,
    required String dir,
  }) async {
    final res = await biliHttp.post(
      Api.uploadImage,
      data: FormData.fromMap({
        'bucket': bucket,
        'file': await MultipartFile.fromFile(path),
        'dir': dir,
        'csrf': activeAccounts.main.csrf,
      }),
    );
    return res.field();
  }

  static Future<LoadingState<UploadBfsResData>> uploadBfs({
    required String path,
    String? category,
    String? biz,
    CancelToken? cancelToken,
  }) async {
    final actor = activeAccounts.main;
    final file = await MultipartFile.fromFile(path);
    if (cancelToken?.isCancelled == true ||
        !identical(actor, activeAccounts.main)) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    final res = await biliHttp.post(
      Api.uploadBfs,
      options: Options(extra: {'account': actor}),
      data: FormData.fromMap({
        'file_up': file,
        'category': ?category,
        'biz': ?biz,
        'csrf': actor.csrf,
      }),
      cancelToken: cancelToken,
    );
    return res.payload(UploadBfsResData.fromJson);
  }

  static Future<LoadingState<void>> createTextDynamic(
    Object content,
  ) async {
    String csrf = activeAccounts.main.csrf;
    Map<String, dynamic> data = await WbiSign.makSign({
      'dynamic_id': 0,
      'type': 4,
      'rid': 0,
      'content': content,
      'csrf_token': csrf,
      'csrf': csrf,
    });
    final res = await biliHttp.post(
      Api.createTextDynamic,
      data: data,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> removeDynamic({
    required Object dynIdStr,
    Object? dynType,
    Object? ridStr,
  }) async {
    final actor = activeAccounts.main;
    final res = await biliHttp.post(
      Api.removeDynamic,
      options: Options(extra: {'account': actor}),
      queryParameters: {
        'platform': 'web',
        'csrf': actor.csrf,
      },
      data: {
        "dyn_id_str": dynIdStr,
        "dyn_type": ?dynType,
        "rid_str": ?ridStr,
      },
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> removeMsg(
    Object talkerId,
  ) async {
    String csrf = activeAccounts.main.csrf;
    Map<String, dynamic> data = await WbiSign.makSign({
      'talker_id': talkerId,
      'session_type': 1,
      'build': 0,
      'mobi_app': 'web',
      'csrf_token': csrf,
      'csrf': csrf,
    });
    final res = await biliHttp.post(
      Api.removeMsg,
      data: data,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> delMsgfeed(
    int tp,
    dynamic id,
  ) async {
    String csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.delMsgfeed,
      data: {
        'tp': tp,
        'id': id,
        'build': 0,
        'mobi_app': 'web',
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> delSysMsg(
    Object id,
  ) async {
    String csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.delSysMsg,
      queryParameters: {
        'mobi_app': 'android',
        'csrf': csrf,
      },
      data: {
        'csrf': csrf,
        'ids': [id],
        'station_ids': <int>[],
        'type': 4,
        'mobi_app': 'android',
      },
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> setTop({
    required Object talkerId,
    required int opType,
  }) async {
    String csrf = activeAccounts.main.csrf;
    Map<String, dynamic> data = await WbiSign.makSign({
      'talker_id': talkerId,
      'session_type': 1,
      'op_type': opType,
      'build': 0,
      'mobi_app': 'web',
      'csrf_token': csrf,
      'csrf': csrf,
    });
    final res = await biliHttp.post(
      Api.setTop,
      data: data,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  // 消息标记已读
  static Future<LoadingState<void>> ackSessionMsg({
    required int talkerId,
    required int ackSeqno,
  }) async {
    String csrf = activeAccounts.main.csrf;
    final params = await WbiSign.makSign({
      'talker_id': talkerId,
      'session_type': 1,
      'ack_seqno': ackSeqno,
      'build': 0,
      'mobi_app': 'web',
      'csrf_token': csrf,
      'csrf': csrf,
    });
    final res = await biliHttp.get(Api.ackSessionMsg, queryParameters: params);
    if (res.failure case Failure(
      kind: FailureKind.business,
      :final code,
      :final errMsg,
    )) {
      return Failure(
        'message: $errMsg, msg: ${res.data['msg']}, code: $code',
        code: code,
      );
    }
    return res.acknowledge();
  }

  static Future<LoadingState<void>> msgSetNotice({
    required Object id,
    required int noticeState,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.msgSetNotice,
      data: {
        'mobi_app': 'web',
        'platform': 'web',
        'tp': 0,
        'id': id,
        'notice_state': noticeState,
        'build': 0,
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> setMsgDnd({
    required Object uid,
    required int setting,
    required int dndUid,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.setMsgDnd,
      data: {
        'uid': uid,
        'setting': setting,
        'dnd_uid': dndUid,
        'build': 0,
        'mobi_app': 'web',
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> setPushSs({
    required int setting,
    required int talkerUid,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.setPushSs,
      data: {
        'setting': setting,
        'talker_uid': talkerUid,
        'build': 0,
        'mobi_app': 'web',
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<List<ImUserInfosData>?>> imUserInfos({
    required String uids,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.get(
      Api.imUserInfos,
      queryParameters: {
        'uids': uids,
        'build': 0,
        'mobi_app': 'web',
        'csrf_token': csrf,
        'csrf': csrf,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data'] as List?)
          ?.map((e) => ImUserInfosData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<SessionSsData>> getSessionSs({
    required Object talkerUid,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.get(
      Api.getSessionSs,
      queryParameters: {
        'talker_uid': talkerUid,
        'build': 0,
        'mobi_app': 'web',
        'csrf_token': csrf,
        'csrf': csrf,
      },
    );
    return res.payload(SessionSsData.fromJson);
  }

  static Future<LoadingState<List<UidSetting>?>> getMsgDnd({
    required Object uidsStr,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.get(
      Api.getMsgDnd,
      queryParameters: {
        'own_uid': activeAccounts.main.mid,
        'uids_str': uidsStr,
        'build': 0,
        'mobi_app': 'web',
        'csrf_token': csrf,
        'csrf': csrf,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data']?['uid_settings'] as List?)
          ?.map((e) => UidSetting.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<SingleUnreadData>> msgUnread() async {
    final res = await biliHttp.get(
      Api.msgUnread,
      queryParameters: {
        'build': 0,
        'mobi_app': 'web',
        'unread_type': 0,
        'web_location': 333.1365,
      },
    );
    return res.payload(SingleUnreadData.fromJson);
  }

  static Future<LoadingState<MsgFeedUnreadData>> msgFeedUnread() async {
    final res = await biliHttp.get(
      Api.msgFeedUnread,
      queryParameters: {
        'build': 0,
        'mobi_app': 'web',
        'web_location': 333.1365,
      },
    );
    return res.payload(MsgFeedUnreadData.fromJson);
  }

  static Future<LoadingState<void>> imMsgReport({
    required int accusedUid,
    required int reasonType,
    required String reasonDesc,
    required Map<String, dynamic> comment,
    required Map<String, dynamic> extra,
  }) async {
    final res = await biliHttp.post(
      Api.imMsgReport,
      data: {
        'biz_code': 4,
        'accused_uid': accusedUid,
        'object_id': accusedUid,
        'reason_type': reasonType,
        'reason_desc': reasonDesc,
        'module': 604,
        'comment': jsonEncode(comment),
        'extra': jsonEncode(extra),
        'csrf': activeAccounts.main.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }
}
