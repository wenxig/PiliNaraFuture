import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/fans_medal/medal_setting_mixin.dart';
import 'package:pilinarafuture/pages/fans_medal/view.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/fans_medal/view.dart';
import 'package:pilinarafuture/pages/member/widget/medal_widget.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

mixin LiveMedalMixin<T extends StatefulWidget>
    on State<T>, MedalSettingMixin<T> {
  ColorScheme get colorScheme;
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
      return GestureDetector(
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
      return GestureDetector(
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

  Future<void> showMedalDialog({bool refresh = true}) async {
    final isPortrait =
        (MediaQuery.orientationOf(context) == Orientation.portrait);
    showModalBottomSheet(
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
          onOpenSetting: () {
            finishRoute(context);
            showMedalSettingDialog();
          },
          onOpenManage: () {
            finishRoute(context);
            Get.key.currentState!
                .push(
                  PublishRoute(
                    motion: PublishMotion.fade,
                    pageBuilder: (_, _, _) => const FansMedalPage(),
                  ),
                )
                .whenComplete(liveController.getUserMedal);
          },
        ),
      ),
    );
  }
}
