import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide showBottomSheet;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/video/presentation/action_item.dart';
import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/download_panel/open.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/ios_pip.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';

const playerBtnWidth = 42.0;
const playerBtnHeight = 34.0;
const playerBtnStyle = ButtonStyle(padding: WidgetStatePropertyAll(.zero));

/// Both the video bar and the free canvas use the same commands and the
/// same availability conditions. Only the chosen host mounts each button.
({
  Map<PlayerLayoutControl, Widget> header,
  Map<PlayerLayoutControl, Widget> actions,
})
videoButtons(BuildContext context, CommonIntroController introController) {
  final videoDetailCtr = introController.videoDetailCtr;
  final plPlayerController = videoDetailCtr.plPlayerController;
  final isFullScreen = plPlayerController.isFullScreen.value;
  final isFileSource = videoDetailCtr.isFileSource;
  final hold = context.watchFeature<TripleInput>();
  final actionWidgets = <PlayerLayoutControl, Widget>{
    PlayerLayoutControl.like: SizedBox(
      width: playerBtnWidth,
      height: playerBtnHeight,
      child: SignalBuilder(
        builder: (_) => ActionItem(
          expand: false,
          icon: const Icon(FontAwesomeIcons.thumbsUp, color: Colors.white),
          selectIcon: const Icon(FontAwesomeIcons.solidThumbsUp),
          selectStatus: introController.hasLike.value,
          semanticsLabel: tr(
            'pages.video.widgets.header_control.semanticslabel_aced5d7f',
          ),
          animation: hold.progress,
          onStartTriple: () {
            plPlayerController.tripling = true;
            hold.start();
          },
          onCancelTriple: ([bool isTapUp = false]) {
            plPlayerController
              ..tripling = false
              ..hideTaskControls();
            hold.end(isTapUp);
          },
        ),
      ),
    ),
    PlayerLayoutControl.coin: SizedBox(
      width: playerBtnWidth,
      height: playerBtnHeight,
      child: SignalBuilder(
        builder: (_) => ActionItem(
          expand: false,
          animation: hold.progress,
          icon: const Icon(FontAwesomeIcons.b, color: Colors.white),
          selectIcon: const Icon(FontAwesomeIcons.b),
          onTap: () => introController.actionCoinVideo(context),
          selectStatus: introController.hasCoin,
          semanticsLabel: tr(
            'pages.video.widgets.header_control.semanticslabel_9e7e005e',
          ),
        ),
      ),
    ),
    PlayerLayoutControl.favorite: SizedBox(
      width: playerBtnWidth,
      height: playerBtnHeight,
      child: SignalBuilder(
        builder: (_) => ActionItem(
          expand: false,
          animation: hold.progress,
          icon: const Icon(FontAwesomeIcons.star, color: Colors.white),
          selectIcon: const Icon(FontAwesomeIcons.solidStar),
          onTap: () => introController.showFavBottomSheet(context),
          onLongPress: () =>
              introController.showFavBottomSheet(context, isLongPress: true),
          selectStatus: introController.hasFav.value,
          semanticsLabel: tr(
            'pages.video.widgets.header_control.semanticslabel_60a53514',
          ),
        ),
      ),
    ),
    PlayerLayoutControl.download: SizedBox(
      width: playerBtnWidth,
      height: playerBtnHeight,
      child: ActionItem(
        expand: false,
        icon: const Icon(CustomIcons.download, color: Colors.white),
        onTap: () => openVideoDownload(context, introController),
        text: tr('pages.video.widgets.header_control.text_e3ca04a9'),
        semanticsLabel: tr(
          'pages.video.widgets.header_control.semanticslabel_e3ca04a9',
        ),
      ),
    ),
    PlayerLayoutControl.share: SizedBox(
      width: playerBtnWidth,
      height: playerBtnHeight,
      child: ActionItem(
        expand: false,
        icon: const Icon(
          FontAwesomeIcons.shareFromSquare,
          color: Colors.white,
        ),
        onTap: () => introController.actionShareVideo(context),
        semanticsLabel: tr(
          'pages.video.widgets.header_control.semanticslabel_7e564575',
        ),
      ),
    ),
  };

  final headerWidgets = <PlayerLayoutControl, Widget>{
    if (PlatformUtils.isDesktop && !plPlayerController.isDesktopPip)
      PlayerLayoutControl.pin: SignalBuilder(
        builder: (_) {
          final isAlwaysOnTop = plPlayerController.isAlwaysOnTop.value;
          return SizedBox(
            width: playerBtnWidth,
            height: playerBtnHeight,
            child: IconButton(
              style: playerBtnStyle,
              tooltip: isAlwaysOnTop ? tr('action.unpin') : tr('action.pin'),
              onPressed: () =>
                  plPlayerController.setAlwaysOnTop(!isAlwaysOnTop),
              icon: isAlwaysOnTop
                  ? const Icon(size: 19, Icons.push_pin, color: Colors.white)
                  : const Icon(
                      size: 19,
                      Icons.push_pin_outlined,
                      color: Colors.white,
                    ),
            ),
          );
        },
      ),
    if (!isFileSource &&
        (kDebugMode || plPlayerController.blockConfig.enableSponsorBlock))
      PlayerLayoutControl.sponsorSubmit: SizedBox(
        width: playerBtnWidth,
        height: playerBtnHeight,
        child: IconButton(
          tooltip: tr('pages.video.widgets.header_control.tooltip_c015543e'),
          style: playerBtnStyle,
          onPressed: () => videoDetailCtr.onBlock(context),
          icon: const Icon(
            CustomIcons.shield_play_arrow,
            size: 20,
            color: Colors.white,
          ),
        ),
      ),
    if (plPlayerController.blockConfig.enableBlock)
      PlayerLayoutControl.sponsorInfo: SignalBuilder(
        builder: (_) => videoDetailCtr.segmentProgressList.isNotEmpty
            ? SizedBox(
                width: playerBtnWidth,
                height: playerBtnHeight,
                child: IconButton(
                  tooltip: tr(
                    'pages.video.widgets.header_control.tooltip_a3c7f3f1',
                  ),
                  style: playerBtnStyle,
                  onPressed: () => videoDetailCtr.showSBDetail(context),
                  icon: const Icon(
                    MdiIcons.advertisements,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
    if ((PlatformUtils.isAndroid && PiliAndroidHelper.isPipAvailable) ||
        (PlatformUtils.isIOS && IOSPipHelper.isAvailable) ||
        (PlatformUtils.isDesktop && !isFullScreen))
      PlayerLayoutControl.pip: SizedBox(
        width: playerBtnWidth,
        height: playerBtnHeight,
        child: IconButton(
          tooltip: tr('pages.video.widgets.header_control.tooltip_850875a7'),
          style: playerBtnStyle,
          onPressed: () {
            if (PlatformUtils.isDesktop) {
              plPlayerController.toggleDesktopPip();
            } else {
              plPlayerController.enterPip();
            }
          },
          icon: const Icon(
            Icons.picture_in_picture_outlined,
            size: 19,
            color: Colors.white,
          ),
        ),
      ),
  };

  return (header: headerWidgets, actions: actionWidgets);
}
