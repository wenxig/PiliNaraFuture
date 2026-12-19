import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/utils/storage_pref.dart';

enum MemberTabType {
  def('models.memberTabType.def'),
  home('models.memberTabType.home'),
  dynamic('models.memberTabType.dynamic'),
  contribute('models.memberTabType.contribute'),
  favorite('models.memberTabType.favorite'),
  bangumi('models.memberTabType.bangumi'),
  cheese('models.memberTabType.cheese'),
  shop('models.memberTabType.shop');

  static bool showMemberShop = Pref.showMemberShop;

  static bool contains(String type) {
    if (type == shop.name && !showMemberShop) {
      return false;
    }
    for (final e in MemberTabType.values) {
      if (e.name == type) {
        return true;
      }
    }
    return false;
  }

  String get title => tr(_titleKey);
  final String _titleKey;
  const MemberTabType(this._titleKey);
}
