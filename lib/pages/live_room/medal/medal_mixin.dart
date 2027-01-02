import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/publish_route.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/live/presentation/medal_settings.dart';
import 'package:pilinarafuture/features/people/presentation/medal_badge.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/fans_medal/view.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/fans_medal/view.dart';
import 'package:pilinarafuture/platform/environment.dart';

mixin LiveMedalMixin<T extends StatefulWidget> on State<T> {
  ThemeData? get pageTheme => null;
  LiveRoomController get liveController;

  Widget? get medalBtn {
    if (liveController.isMainLogin) {
      return SignalBuilder(builder: (_) => buildMedalBtn());
    }
    return null;
  }

  Widget buildMedalBtn() {
    final medal = liveController.medal.value;
    if (medal != null) {
      return PressTarget(
        behavior: .translucent,
        onTap: showMedalDialog,
        child: Padding(
          padding: const .symmetric(vertical: 5),
          child: MedalWidget.fromMedalInfo(
            medal: medal,
            padding: MedalWidget.mediumPadding,
          ),
        ),
      );
    } else if (liveController.hasMedal) {
      return PressTarget(
        behavior: .translucent,
        onTap: showMedalDialog,
        child: Container(
          margin: const .symmetric(vertical: 5),
          padding: const .symmetric(horizontal: 4, vertical: 3),
          decoration: BoxDecoration(
            border: .all(color: Colors.white70),
            borderRadius: const .all(.circular(4)),
          ),
          child: Text(
            tr('pages.live_room.medal.medal_mixin.text_61221a06'),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1,
            ),
            strutStyle: const StrutStyle(fontSize: 12, height: 1, leading: 0),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> showMedalDialog() async {
    final isPortrait =
        (MediaQuery.orientationOf(context) == Orientation.portrait);
    final action = await showAppSheet<_MedalAction>(
      context: context,
      useSafeArea: true,
      clipBehavior: Clip.hardEdge,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 450),
      builder: (context) => FractionallySizedBox(
        widthFactor: 1.0,
        heightFactor: PlatformUtils.isMobile && !isPortrait ? 1.0 : 0.5,
        child: FansMedalPanel(
          liveRoomController: liveController,
          onOpenSetting: () => finishRoute(context, _MedalAction.settings),
          onOpenManage: () => finishRoute(context, _MedalAction.manage),
        ),
      ),
    );
    if (!mounted || action == null || liveController.disposed) return;
    switch (action) {
      case _MedalAction.settings:
        await showMedalSettings(context, theme: pageTheme);
      case _MedalAction.manage:
        final room = liveController;
        await Navigator.of(context).push(
          PublishRoute<void>(
            motion: PublishMotion.fade,
            pageBuilder: (_, _, _) => const FansMedalPage(),
          ),
        );
        await room.getUserMedal();
    }
  }
}

enum _MedalAction { settings, manage }
