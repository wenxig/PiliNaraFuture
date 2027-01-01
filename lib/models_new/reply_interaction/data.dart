import 'package:pilinarafuture/models_new/reply_interaction/interact_status.dart';

class ReplyInteractData {
  InteractStatus upReplySelection;
  InteractStatus upReply;
  // InteractStatus upDm;

  ReplyInteractData.fromJson(Map<String, dynamic> json)
    : upReplySelection = InteractStatus.fromJson(
        json["up_reply_selection"] as Map<String, dynamic>,
      ),
      upReply = InteractStatus.fromJson(
        json["up_reply"] as Map<String, dynamic>,
      );
}
