import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/reply/content.dart';
import 'package:pilinarafuture/models_new/reply/folder.dart';
import 'package:pilinarafuture/models_new/reply/member.dart';
import 'package:pilinarafuture/models_new/reply/reply_control.dart';
import 'package:pilinarafuture/models_new/reply/up_action.dart';

class ReplyItemModel {
  int? rpid;
  int? oid;
  int? type;
  int? mid;
  int? root;
  int? parent;
  int? dialog;
  int? count;
  int? rcount;
  int? state;
  int? fansgrade;
  int? attr;
  int? ctime;
  String? midStr;
  String? oidStr;
  String? rpidStr;
  String? rootStr;
  String? parentStr;
  String? dialogStr;
  int? like;
  int? action;
  ReplyMember? member;
  ReplyContent? content;
  List<ReplyItemModel>? replies;
  int? assist;
  UpAction? upAction;
  bool? invisible;
  ReplyControl? replyControl;
  ReplyFolder? folder;
  int? dynamicId;
  String? dynamicIdStr;
  String? noteCvidStr;
  String? trackInfo;

  ReplyItemModel.fromJson(Map<String, dynamic> json)
    : rpid = json['rpid'] as int?,
      oid = json['oid'] as int?,
      type = json['type'] as int?,
      mid = json['mid'] as int?,
      root = json['root'] as int?,
      parent = json['parent'] as int?,
      dialog = json['dialog'] as int?,
      count = json['count'] as int?,
      rcount = json['rcount'] as int?,
      state = json['state'] as int?,
      fansgrade = json['fansgrade'] as int?,
      attr = json['attr'] as int?,
      ctime = json['ctime'] as int?,
      midStr = json['mid_str'] as String?,
      oidStr = json['oid_str'] as String?,
      rpidStr = json['rpid_str'] as String?,
      rootStr = json['root_str'] as String?,
      parentStr = json['parent_str'] as String?,
      dialogStr = json['dialog_str'] as String?,
      like = json['like'] as int?,
      action = json['action'] as int?,
      member = json.object('member', ReplyMember.fromJson),
      content = json.object('content', ReplyContent.fromJson),
      replies = json.objects('replies', ReplyItemModel.fromJson),
      assist = json['assist'] as int?,
      upAction = json.object('up_action', UpAction.fromJson),
      invisible = json['invisible'] as bool?,
      replyControl = json.object('reply_control', ReplyControl.fromJson),
      folder = json.object('folder', ReplyFolder.fromJson),
      dynamicId = json['dynamic_id'] as int?,
      dynamicIdStr = json['dynamic_id_str'] as String?,
      noteCvidStr = json['note_cvid_str'] as String?,
      trackInfo = json['track_info'] as String?;
}
