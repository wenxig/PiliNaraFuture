import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/page_order/page_order_mixin.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

mixin PageOrderBtnMixin<S extends StatefulWidget, R, T> on State<S> {
  PageOrderMixin<R, T> get controller;

  Widget get pageOrderBtn => Builder(
    builder: (context) => StaticPopupMenuButton<bool>(
      icon: controller.pageDesc
          ? const Icon(MdiIcons.sortNumericDescending)
          : const Icon(MdiIcons.sortNumericAscending),
      initialValue: controller.pageDesc,
      tooltip: tr(
        'pages.common.page_order.page_order_btn_mixin.tooltip_3045f621',
      ),
      onSelected: (value) {
        controller.updatePageOrder(value);
        (context as Element).markNeedsBuild();
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: false,
          child: Text(
            tr('pages.common.page_order.page_order_btn_mixin.text_6d916243'),
          ),
        ),
        PopupMenuItem(
          value: true,
          child: Text(
            tr('pages.common.page_order.page_order_btn_mixin.text_7fd0cf65'),
          ),
        ),
      ],
    ),
  );
}
