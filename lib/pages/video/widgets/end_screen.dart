import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/ugc_action.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/video_end_screen.dart';

class VideoEndScreen extends StatelessWidget {
  const VideoEndScreen({
    super.key,
    required this.intro,
    required this.items,
    required this.onSelect,
  });
  final UgcIntroController intro;
  final List<HotVideoItemModel> items;
  final ValueChanged<HotVideoItemModel> onSelect;

  @override
  Widget build(BuildContext context) {
    final detail = intro.videoDetailCtr;
    final player = detail.plPlayerController;
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      child: EntryFade(
        duration: AppMotion.layout,
        child: ColoredBox(
          color: const Color(0xED171719),
          child: SafeArea(
            child: EndScreenLayout(
              onExit: () => player.triggerFullScreen(status: false),
              onDismiss: () {
                detail.endScreen.dismiss();
                player.controls = true;
              },
              author: SignalBuilder(
                builder: (_) {
                  final video = intro.videoDetail.value;
                  final owner = video.owner;
                  final attr = intro.followStatus.value.attribute ?? 0;
                  return Row(
                    children: [
                      PendantAvatar(
                        owner?.face,
                        size: 58,
                        mid: owner?.mid,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              owner?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                            if (owner?.mid != null &&
                                video.staff?.isNotEmpty != true &&
                                attr != -10)
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: attr == 0
                                      ? const Color(0xffcc5078)
                                      : Colors.white24,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () =>
                                    intro.actionRelationMod(context),
                                child: Text(
                                  tr(switch (attr) {
                                    0 => 'pages.video.introduction.ugc.view.text_e3a3699a',
                                    128 => 'pages.video.introduction.ugc.view.text_7e661099',
                                    _ => 'pages.video.introduction.ugc.view.text_9fe1d0c9',
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              actions: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _action(Icons.replay_rounded, tr('player.replay'), () {
                    detail.endScreen.dismiss();
                    player.play(repeat: true, userInitiated: true);
                  }),
                  const SizedBox(
                    height: 40,
                    child: VerticalDivider(color: Colors.white24),
                  ),
                  for (final type in UgcActionType.values)
                    SizedBox(
                      width: 68,
                      child: UgcAction(type: type, intro: intro, overlay: true),
                    ),
                  _action(
                    Icons.share_outlined,
                    tr(
                      'pages.video.widgets.header_control.semanticslabel_7e564575',
                    ),
                    () => intro.actionShareVideo(context),
                  ),
                ],
              ),
              items: items,
              onSelect: onSelect,
            ),
          ),
        ),
      ),
    );
  }

  Widget _action(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return TextButton(
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 26, color: Colors.white),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
