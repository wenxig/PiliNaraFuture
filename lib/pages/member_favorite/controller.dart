import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/space/space_fav/data.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/pages/common/common_data_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberFavoriteCtr
    extends CommonDataController<List<SpaceFavData>?, List<SpaceFavData>?> {
  MemberFavoriteCtr({
    required this.mid,
  });

  final int mid;

  late int favPage = 2;
  bool _favExpand = true;
  final Signal<bool> favEnd = signal(true);
  final Signal<SpaceFavData> favState = signal(SpaceFavData());

  late int subPage = 2;
  bool _subExpand = true;
  final Signal<bool> subEnd = signal(true);
  final Signal<SpaceFavData> subState = signal(SpaceFavData());

  bool isExpand(bool isFav) {
    return isFav ? _favExpand : _subExpand;
  }

  void setExpand(bool isFav) {
    if (isFav) {
      flag = _favExpand;
      _favExpand = !_favExpand;
    } else {
      _subExpand = !_subExpand;
    }
  }

  bool flag = false;

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    favPage = 2;
    subPage = 2;
    return super.onRefresh();
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<List<SpaceFavData>?> response,
  ) {
    try {
      List<SpaceFavData> res = response.response!;
      favState.value = res.first;
      subState.value = res[1];

      favEnd.value =
          (res.first.mediaListResponse?.count ?? -1) <=
          (res.first.mediaListResponse?.list?.length ?? -1);
      subEnd.value =
          (res[1].mediaListResponse?.count ?? -1) <=
          (res[1].mediaListResponse?.list?.length ?? -1);
    } catch (e) {
      if (kDebugMode) debugPrint(e.toString());
    }
    loadingState.value = response;
    return true;
  }

  Future<void> userFavFolder() async {
    try {
      final res = await biliHttp.get(
        Api.userFavFolder,
        queryParameters: {
          'pn': favPage,
          'ps': 20,
          'up_mid': mid,
        },
      );
      if (res.data['code'] == 0) {
        favPage++;
        final data = res.data['data'];
        if (data != null) {
          favEnd.value = data['has_more'] == false;
          final list = (data['list'] as List<dynamic>?)
              ?.map((item) => SpaceFavItemModel.fromJson(item))
              .toList();
          if (list != null && list.isNotEmpty) {
            favState
              ..value.mediaListResponse!.list!.addAll(list)
              ..notifyMutation();
          } else {
            favEnd.value = true;
          }
        } else {
          favEnd.value = true;
        }
      } else {
        SmartDialog.showToast(res.data['message']);
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  Future<void> userSubFolder() async {
    try {
      final res = await biliHttp.get(
        Api.userSubFolder,
        queryParameters: {
          'up_mid': mid,
          'ps': 20,
          'pn': subPage,
          'platform': 'web',
        },
      );
      if (res.data['code'] == 0) {
        subPage++;
        final data = res.data['data'];
        if (data != null) {
          subEnd.value = data['has_more'] == false;
          final list = (data['list'] as List<dynamic>?)
              ?.map((item) => SpaceFavItemModel.fromJson(item))
              .toList();
          if (list != null && list.isNotEmpty) {
            subState
              ..value.mediaListResponse!.list!.addAll(list)
              ..notifyMutation();
          } else {
            subEnd.value = true;
          }
        } else {
          subEnd.value = true;
        }
      } else {
        SmartDialog.showToast(res.data['message']);
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  @override
  Future<LoadingState<List<SpaceFavData>?>> customGetData() =>
      FavHttp.spaceFav(mid: mid);
}
