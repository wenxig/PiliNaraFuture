import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/related_picker.dart';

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
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutQuart,
        builder: (_, value, child) => Opacity(opacity: value, child: child),
        child: ColoredBox(
          color: const Color(0xED171719),
          child: SafeArea(
            child: EndScreenLayout(
              onExit: () => player.triggerFullScreen(status: false),
              onDismiss: () {
                detail.endScreen.dismiss();
                player.controls = true;
              },
              author: Obx(() {
                final video = intro.videoDetail.value;
                final owner = video.owner;
                final attr = intro.followStatus.value.attribute ?? 0;
                return Row(
                  children: [
                    NetworkImgLayer(
                      src: owner?.face,
                      type: .avatar,
                      width: 58,
                      height: 58,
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
                              onPressed: () => intro.actionRelationMod(context),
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
              }),
              actions: Obx(
                () => Row(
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
                    _action(
                      Icons.thumb_up_outlined,
                      tr(
                        'pages.video.widgets.header_control.semanticslabel_aced5d7f',
                      ),
                      intro.actionLikeVideo,
                      intro.hasLike.value,
                    ),
                    _action(
                      Icons.monetization_on_outlined,
                      tr(
                        'pages.video.widgets.header_control.semanticslabel_9e7e005e',
                      ),
                      intro.actionCoinVideo,
                      intro.hasCoin,
                    ),
                    _action(
                      Icons.star_outline_rounded,
                      tr(
                        'pages.video.widgets.header_control.semanticslabel_60a53514',
                      ),
                      () => intro.showFavBottomSheet(context),
                      intro.hasFav.value,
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
    VoidCallback onTap, [
    bool active = false,
  ]) {
    final color = active ? const Color(0xffff80a5) : Colors.white;
    return TextButton(
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 26, color: color),
          Text(label, style: TextStyle(color: color, fontSize: 13)),
        ],
      ),
    );
  }
}

class EndScreenLayout extends StatelessWidget {
  const EndScreenLayout({
    super.key,
    required this.onExit,
    required this.onDismiss,
    required this.author,
    required this.actions,
    required this.items,
    required this.onSelect,
  });
  final VoidCallback onExit;
  final VoidCallback onDismiss;
  final Widget author;
  final Widget actions;
  final List<HotVideoItemModel> items;
  final ValueChanged<HotVideoItemModel> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 600;
      final height = (size.maxHeight * .25).clamp(82.0, 144.0);
      final buttons = FittedBox(fit: BoxFit.scaleDown, child: actions);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: onExit,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(flex: 2, child: author),
                              Expanded(flex: 3, child: buttons),
                            ],
                          )
                        : Column(spacing: 14, children: [author, buttons]),
                  ),
                  if (items.isNotEmpty) ...[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        (size.maxHeight * .08).clamp(12, 48),
                        20,
                        10,
                      ),
                      child: Text(
                        tr('video.tab.related'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 1, end: 0),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutQuart,
                      builder: (_, offset, child) => FractionalTranslation(
                        translation: Offset(offset, 0),
                        child: child,
                      ),
                      child: RelatedStrip(
                        items: items,
                        height: height,
                        detailed: true,
                        onSelect: onSelect,
                        onDismiss: onDismiss,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
