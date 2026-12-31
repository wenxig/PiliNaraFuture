import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/features/messages/data/inbox.dart';
import 'package:pilinarafuture/features/messages/presentation/inbox.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show ThreeDotItem, ThreeDotItemType, IMSettingType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/contact/view.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';

extension ThreeDotItemTypeExt on ThreeDotItemType {
  Icon get icon => switch (this) {
    ThreeDotItemType.THREE_DOT_ITEM_TYPE_MSG_SETTING => const Icon(
      Icons.settings,
      size: 20,
    ),
    ThreeDotItemType.THREE_DOT_ITEM_TYPE_READ_ALL => const Icon(
      Icons.cleaning_services,
      size: 20,
    ),
    ThreeDotItemType.THREE_DOT_ITEM_TYPE_CLEAR_LIST => const Icon(
      Icons.delete_forever_outlined,
      size: 20,
    ),
    ThreeDotItemType.THREE_DOT_ITEM_TYPE_UP_HELPER => const Icon(
      Icons.live_tv,
      size: 20,
    ),
    ThreeDotItemType.THREE_DOT_ITEM_TYPE_CONTACTS => const Icon(
      Icons.account_box_outlined,
      size: 20,
    ),
    ThreeDotItemType.THREE_DOT_ITEM_TYPE_FANS_GROUP_HELPER => const Icon(
      Icons.notifications_none,
      size: 20,
    ),
    _ => const Icon(MdiIcons.circleMedium, size: 20),
  };

  void action({
    required BuildContext context,
    required InboxController controller,
    required ThreeDotItem item,
  }) {
    Future<void> apply(InboxBulk operation) async {
      final response = await controller.bulk(operation);
      if (response == null) return;
      if (!response.isSuccess) {
        response.toast();
      } else if (operation == InboxBulk.read) {
        SmartDialog.showToast(
          tr('pages.common.common_whisper_controller.showtoast_0e194cdf'),
        );
      }
    }

    switch (this) {
      case ThreeDotItemType.THREE_DOT_ITEM_TYPE_READ_ALL:
        showConfirmDialog(
          context: context,
          title: Text(tr('utils.extension.three_dot_ext.text_a8f013fe')),
          content: Text(tr('utils.extension.three_dot_ext.text_f9b28b78')),
          onConfirm: () => apply(.read),
        );
      case ThreeDotItemType.THREE_DOT_ITEM_TYPE_CLEAR_LIST:
        showConfirmDialog(
          context: context,
          title: Text(tr('utils.extension.three_dot_ext.text_a23802c6')),
          content: Text(tr('utils.extension.three_dot_ext.text_013e856d')),
          onConfirm: () => apply(.delete),
        );
      case ThreeDotItemType.THREE_DOT_ITEM_TYPE_MSG_SETTING:
        openPage<void>(
          context,
          (_) => const WhisperSettingsPage(
            imSettingType: IMSettingType.SETTING_TYPE_NEED_ALL,
          ),
        );
      case ThreeDotItemType.THREE_DOT_ITEM_TYPE_UP_HELPER:
        dynamic talkerId = RegExp(r'/(\d{3,})').firstMatch(item.url)?.group(1);
        if (talkerId != null) {
          talkerId = int.parse(talkerId);
          nav.push(
            whisperDetailTarget((
              talkerId: talkerId,
              mid: null,
              isLive: false,
              name: item.title,
              face: switch (talkerId) {
                844424930131966 => 'https://message.biliimg.com/bfs/im/489a63efadfb202366c2f88853d2217b5ddc7a13.png',
                844424930131964 => 'https://i0.hdslb.com/bfs/im_new/58eda511672db078466e7ab8db22a95c1503684976.png',
                _ => item.icon,
              },
            )),
          );
        }
      case ThreeDotItemType.THREE_DOT_ITEM_TYPE_CONTACTS:
        openPage<void>(context, (_) => const ContactPage(isFromSelect: false));
      default:
        SmartDialog.showToast('TODO: $name');
    }
  }
}
