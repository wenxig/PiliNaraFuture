import 'package:pilinarafuture/models/common/reply/reply_option_type.dart';

/// A submission snapshot. Rich text already includes its ordinary text runs.
/// An empty attach_card is significant to the existing web endpoints.
final class PostPayload {
  PostPayload({
    this.editingId,
    this.repostId,
    this.rid,
    this.dynType,
    this.rawText,
    this.pictures,
    this.publishTime,
    this.replyOption,
    this.isPrivate = false,
    this.extraContent,
    this.topic,
    this.title,
    this.reservation,
  }) : assert(
         editingId == null ||
             (rid == null && publishTime == null && reservation == null),
       );

  final Object? editingId;
  final Object? repostId;
  final int? rid;
  final int? dynType;
  final String? rawText;
  final List<Map<String, dynamic>>? pictures;
  final int? publishTime;
  final ReplyOptionType? replyOption;
  final bool isPrivate;
  final List<Map<String, dynamic>>? extraContent;
  final ({int id, String name})? topic;
  final String? title;
  final ({int? id})? reservation;

  bool get editing => editingId != null;
  bool get checkVisibility => !editing && !isPrivate && publishTime == null;
  int uploadOwner(int mid) => rid == null ? mid : 0;

  Map<String, dynamic> encode(String uploadId) => {
    'dyn_req': {
      'content': {
        'contents': [
          if (rawText != null) {'raw_text': rawText, 'type': 1, 'biz_id': ''},
          ...?extraContent,
        ],
        if (title?.isNotEmpty == true) 'title': title,
      },
      if (isPrivate || replyOption != null || publishTime != null)
        'option': {
          if (isPrivate) 'private_pub': 1,
          'timer_pub_time': ?publishTime,
          if (replyOption == ReplyOptionType.close)
            'close_comment': 1
          else if (replyOption == ReplyOptionType.choose)
            'up_choose_comment': 1,
        },
      'scene': rid != null
          ? 5
          : repostId != null
          ? 4
          : pictures != null
          ? 2
          : 1,
      'pics': ?pictures,
      'attach_card': reservation == null
          ? null
          : {
              'common_card': {
                'type': 14,
                'biz_id': reservation?.id,
                'reserve_source': 0,
                'reserve_lottery': 0,
              },
            },
      'upload_id': uploadId,
      'meta': {
        'app_meta': {'from': 'create.dynamic.web', 'mobi_app': 'web'},
      },
      if (topic case final item?)
        'topic': {
          'id': item.id,
          'name': item.name,
          'from_source': 'dyn.web.list',
          'from_topic_id': 0,
        },
    },
    if (editing) 'dyn_id_str': editingId.toString(),
    if (repostId != null || rid != null)
      'web_repost_src': {
        if (repostId != null)
          'dyn_id_str': editing ? repostId.toString() : repostId,
        if (rid != null) 'revs_id': {'dyn_type': dynType, 'rid': rid},
      },
  };
}
