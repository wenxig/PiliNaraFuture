import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/settings/settings.dart';

enum BarLayout {
  tabs,
  navigation;

  StoredKey<List<int>> get setting => switch (this) {
    tabs => K.tabBarSort,
    navigation => K.navBarSort,
  };

  List<EnumWithLabel> get options => switch (this) {
    tabs => HomeTabType.values,
    navigation => NavigationBarType.defaultOrder,
  };

  String get title => switch (this) {
    tabs => tr('navigation.tabs'),
    navigation => tr('navigation.navbar'),
  };
}
