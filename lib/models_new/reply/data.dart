import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/reply/control.dart';
import 'package:pilinarafuture/models_new/reply/cursor.dart';
import 'package:pilinarafuture/models_new/reply/reply.dart';
import 'package:pilinarafuture/models_new/reply/top.dart';
import 'package:pilinarafuture/models_new/reply/up_selection.dart';
import 'package:pilinarafuture/models_new/reply/upper.dart';

class ReplyData {
  ReplyCursor? cursor;
  List<ReplyItemModel>? replies;
  Top? top;
  List<ReplyItemModel>? topReplies;
  UpSelection? upSelection;
  int? assist;
  int? blacklist;
  int? vote;
  Upper? upper;
  ReplyControl? control;
  int? note;
  dynamic esportsGradeCard;
  dynamic callbacks;
  String? contextFeature;

  ReplyData.fromJson(Map<String, dynamic> json)
    : cursor = json.object('cursor', ReplyCursor.fromJson),
      replies = json.objects('replies', ReplyItemModel.fromJson),
      top = json.object('top', Top.fromJson),
      topReplies = json.objects('top_replies', ReplyItemModel.fromJson),
      upSelection = json.object('up_selection', UpSelection.fromJson),
      assist = json['assist'] as int?,
      blacklist = json['blacklist'] as int?,
      vote = json['vote'] as int?,
      upper = json.object('upper', Upper.fromJson),
      control = json.object('control', ReplyControl.fromJson),
      note = json['note'] as int?,
      esportsGradeCard = json['esports_grade_card'] as dynamic,
      callbacks = json['callbacks'] as dynamic,
      contextFeature = json['context_feature'] as String?;
}
