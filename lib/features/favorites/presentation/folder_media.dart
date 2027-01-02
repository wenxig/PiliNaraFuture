import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/features/favorites/presentation/media_actions.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';

Future<bool> confirmFolderRemoval(BuildContext context) => showConfirmDialog(
  context: context,
  title: Text(tr('pages.fav_detail.controller.text_f56c6c82')),
  content: Text(tr('pages.fav_detail.controller.text_cb1a1b6b')),
);

mixin FolderMedia on MediaActions<FavDetailData, FavDetailItemModel> {
  bool get isOwner;
  int get mediaId;
  Future<bool> Function() get confirmRemoval;
  void onViewFav(FavDetailItemModel item, int? index);

  @override
  int get sourceFolder => mediaId;
  @override
  String? resourceCode(FavDetailItemModel item) {
    if (item.id == null || item.type == null) return null;
    return '${item.id}:${item.type}';
  }

  Future<void> onCancelFav(FavDetailItemModel item) =>
      _remove([item], confirm: false);
  @override
  void onRemove() {
    _remove(allChecked, confirm: true);
  }

  Future<void> _remove(
    Iterable<FavDetailItemModel> items, {
    required bool confirm,
  }) => runAction(() async {
    final resources = items.map(resourceCode).nonNulls.toSet();
    if (resources.isEmpty) return;
    if (confirm && !await confirmRemoval()) return;
    if (!currentAccount) return;
    final result = await FavHttp.favVideo(
      resources: resources.join(','),
      delIds: mediaId.toString(),
    );
    if (!currentAccount) return;
    if (!result.isSuccess) {
      result.toast();
      return;
    }
    reconcileResources(resources);
    SmartDialog.showToast(tr('pages.fav_detail.controller.showtoast_dca60869'));
  });
}
