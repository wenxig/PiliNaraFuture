import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/pages/dynamics/view.dart';
import 'package:pilinarafuture/pages/home/view.dart';
import 'package:pilinarafuture/pages/mine/view.dart';
import 'package:pilinarafuture/pages/shorts/view.dart';
import 'package:material_ui/material_ui.dart';

enum NavigationBarType implements EnumWithLabel {
  home(
    '首页',
    Icon(Icons.home_outlined),
    Icon(Icons.home),
    HomePage(),
  ),
  dynamics(
    '动态',
    Icon(CustomIcons.motion_photos_on_outlined),
    Icon(CustomIcons.motion_photos_on),
    DynamicsPage(),
  ),
  mine(
    '我的',
    Icon(Icons.person_outline),
    Icon(Icons.person),
    MinePage(),
  ),
  // 放在末尾：navBarSort 是持久化索引，追加不会打乱老用户的排序配置
  shorts(
    'Shorts',
    Icon(Icons.smart_display_outlined),
    Icon(Icons.smart_display),
    ShortsPage(),
  ),
  ;

  static const defaultOrder = [home, dynamics, shorts, mine];

  @override
  final String label;
  final Icon icon;
  final Icon selectIcon;
  final Widget page;

  const NavigationBarType(this.label, this.icon, this.selectIcon, this.page);
}
