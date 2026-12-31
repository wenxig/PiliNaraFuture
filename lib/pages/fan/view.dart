import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/pages/fan/controller.dart';
import 'package:pilinarafuture/pages/follow_type/view.dart';
import 'package:pilinarafuture/pages/follow_type/widgets/item.dart';
import 'package:pilinarafuture/pages/share/view.dart' show UserModel;
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/parse_int.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FansPage extends StatefulWidget {
  const FansPage({
    super.key,
    this.userId,
    this.userName,
    this.showName = true,
    this.onSelect,
  });

  final bool showName;
  final ValueChanged<UserModel>? onSelect;

  final int? userId;
  final String? userName;

  @override
  State<FansPage> createState() => _FansPageState();

  static void toFansPage({dynamic mid, String? name}) {
    if (mid == null) {
      return;
    }
    nav.open(RouteId.fan, arguments: {'mid': safeToInt(mid), 'name': name});
  }
}

class _FansPageState extends FollowTypePageState<FansPage> {
  @override
  late final FansController controller;
  late final flag = widget.onSelect == null && controller.isOwner;

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      FansController(widget.showName, widget.userId, widget.userName),
      tag: Utils.generateRandomString(8),
    );
  }

  @override
  PreferredSizeWidget? get appBar => widget.showName
      ? AppBar(
          title: controller.isOwner
              ? Text(tr('pages.fan.view.text_71ad3252'))
              : SignalBuilder(
                  builder: (_) {
                    final name = controller.name.value;
                    if (name != null) {
                      return Text(tr('pages.fan.view.text_e2d674fe', [name]));
                    }
                    return const SizedBox.shrink();
                  },
                ),
        )
      : null;

  @override
  Widget buildItem(int index, FollowItemModel item) {
    void onRemove() => showConfirmDialog(
      context: context,
      title: Text(tr('pages.fan.view.text_d94c5a50', [item.uname])),
      onConfirm: () => controller.onRemoveFan(index, item.mid),
    );

    return FollowTypeItem(
      item: item,
      onTap: () {
        if (widget.onSelect != null) {
          widget.onSelect!(
            UserModel(
              mid: item.mid,
              name: item.uname!,
              avatar: item.face!,
              selected: true,
            ),
          );
          return;
        }
        nav.space(item.mid);
      },
      onLongPress: flag ? onRemove : null,
      onSecondaryTap: flag && !PlatformUtils.isMobile ? onRemove : null,
    );
  }
}
