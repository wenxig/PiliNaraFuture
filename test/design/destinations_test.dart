import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/shell/presentation/destination_icons.dart';
import 'package:pilinarafuture/models/common/fav_type.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/later_view_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/models/common/setting_type.dart';
import 'package:pilinarafuture/pages/setting/sections.dart';

void main() {
  test(
    'saved tab indices, endpoint filters and default layout stay stable',
    () {
      expect(NavigationBarType.values.map((e) => e.name), [
        'home',
        'dynamics',
        'mine',
        'shorts',
      ]);
      expect(NavigationBarType.defaultOrder.map((e) => e.index), [0, 1, 3, 2]);
      expect(HomeTabType.values.map((e) => e.name), [
        'live',
        'rcmd',
        'hot',
        'rank',
        'bangumi',
        'cinema',
      ]);
      expect(FavTabType.values.map((e) => e.name), [
        'video',
        'bangumi',
        'cinema',
        'article',
        'note',
        'topic',
        'cheese',
      ]);
      expect(LaterViewType.values.map((e) => e.type), [0, 2]);
    },
  );

  test('each destination has a separate selected icon', () {
    for (final item in NavigationBarType.values) {
      expect(item.icon.icon, isNotNull);
      expect(item.selectIcon.icon, isNot(item.icon.icon));
    }
    expect(NavigationBarType.home.selectIcon.icon, Icons.home);
    expect(NavigationBarType.shorts.icon.icon, Icons.smart_display_outlined);
  });

  test('standalone settings pages have no synthetic search items', () {
    expect(SettingType.about.settings, isEmpty);
    expect(SettingType.webdavSetting.settings, isEmpty);
  });
}
