import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/reply_reply/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/reply-thread/input.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';

ReplyThreadPage replyThread(RouteInput input) =>
    ReplyThreadPage(threadTarget.read(input));

class ReplyThreadPage extends StatelessWidget {
  const ReplyThreadPage(this.input, {super.key});
  final ThreadInput input;
  @override
  Widget build(BuildContext context) {
    final source = input.uri;
    final linked = input.root == null;
    final body = ViewSafeArea(
      child: VideoReplyReplyPanel(
        enableSlide: false,
        id: input.rpId,
        oid: input.oid,
        rpid: input.rootId,
        firstFloor: input.root,
        isVideoDetail: false,
        replyType: input.type,
        share:
            input.share ??
            (linked ? () => ReplyShare(enterUri: source?.toString()) : null),
        playback: input.playback,
        upMid: input.upMid,
      ),
    );
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('replies.thread')),
        shape: linked
            ? null
            : Border(
                bottom: BorderSide(
                  color: ColorScheme.of(context).outline.withValues(alpha: .1),
                ),
              ),
        actions: linked
            ? [
                IconButton(
                  tooltip: tr('pages.video.reply_reply.view.tooltip_fa96079c'),
                  onPressed: source == null
                      ? null
                      : () =>
                            nav.links.routeUri(source, businessId: input.type),
                  icon: const Icon(Icons.open_in_browser),
                ),
              ]
            : null,
      ),
      body: input.constrainWidth ? body.constraintWidth() : body,
    );
  }
}
