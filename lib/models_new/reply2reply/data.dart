import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/reply/control.dart';
import 'package:pilinarafuture/models_new/reply/reply.dart';
import 'package:pilinarafuture/models_new/reply/upper.dart';
import 'package:pilinarafuture/models_new/reply2reply/page.dart';
import 'package:pilinarafuture/models_new/reply2reply/root.dart';

class ReplyReplyData {
  ReplyPage? page;
  Upper? upper;
  List<ReplyItemModel>? replies;
  ReplyRoot? root;
  ReplyControl? control;

  ReplyReplyData.fromJson(Map<String, dynamic> json)
    : page = json.object('page', ReplyPage.fromJson),
      upper = json.object('upper', Upper.fromJson),
      replies = json.objects('replies', ReplyItemModel.fromJson),
      root = json.object('root', ReplyRoot.fromJson),
      control = json.object('control', ReplyControl.fromJson);
}
