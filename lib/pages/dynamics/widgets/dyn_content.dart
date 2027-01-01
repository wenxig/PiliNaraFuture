import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/additional_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/blocked_item.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/content_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/forward_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/module_panel.dart';

List<Widget> dynContent(
  BuildContext context, {
  required TextLinks links,
  required int floor,
  required ThemeData theme,
  required DynamicItemModel item,
  required bool isSave,
  required bool isDetail,
}) {
  final moduleDynamic = item.modules.moduleDynamic;
  return [
    if (item.type != 'DYNAMIC_TYPE_NONE')
      content(
        context,
        links: links,
        theme: theme,
        isSave: isSave,
        isDetail: isDetail,
        item: item,
        floor: floor,
      ),
    if (item.type == 'DYNAMIC_TYPE_FORWARD' &&
        moduleDynamic?.major?.type != 'MAJOR_TYPE_NONE')
      forwardPanel(
        context,
        theme: theme,
        isSave: isSave,
        orig: item.orig,
        body: (post) => dynContent(
          context,
          theme: theme,
          links: links,
          isSave: isSave,
          isDetail: isDetail,
          item: post,
          floor: floor + 1,
        ),
      )
    else
      module(
        context,
        theme: theme,
        isDetail: isDetail,
        item: item,
        floor: floor,
      ),
    if (moduleDynamic?.additional case final additional?)
      ?addWidget(
        links: links,
        theme: theme,
        context,
        idStr: item.idStr,
        additional: additional,
        floor: floor,
      ),
    if (moduleDynamic?.major?.blocked case final blocked?)
      blockedItem(context, theme: theme, blocked: blocked),
  ];
}
