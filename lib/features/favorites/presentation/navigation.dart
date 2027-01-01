import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/sub-detail/input.dart';
import 'package:pilinarafuture/utils/utils.dart';

Future<void>? openSubscription(
  int id, {
  String? heroTag,
  SubItemModel? subInfo,
}) {
  return nav.push(
    subDetailTarget((id: id, subInfo: subInfo, heroTag: heroTag)),
  );
}

Future<bool?>? openFolder(int id, {String? heroTag}) => nav.open<bool>(
  RouteId.favDetail,
  parameters: {
    'mediaId': id.toString(),
    'heroTag': heroTag ?? Utils.makeHeroTag(id),
  },
);

Future<void>? onPushSub(String label, String heroTag, SubItemModel item) {
  final id = item.id;
  if (item.state == 1 || id == null) {
    SmartDialog.showToast(
      tr('pages.subscription.widgets.item.showtoast_6a54c69d', [label]),
    );
    return null;
  }
  if (item.type == 11) return openFolder(id, heroTag: heroTag);
  return openSubscription(id, heroTag: heroTag, subInfo: item);
}
