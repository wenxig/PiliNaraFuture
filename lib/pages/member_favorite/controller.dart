import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/application/profile.dart';
import 'package:pilinarafuture/features/favorites/data/profile.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/space/space_fav/data.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class MemberFavoriteCtr
    extends DetailPageModel<List<SpaceFavData>?, List<ProfileFolders>> {
  MemberFavoriteCtr({
    required int mid,
    this.fetch = FavHttp.spaceFav,
    ReadProfileFolders read = profileFolderPage,
    AccountSelection? accounts,
  }) : _accounts = accounts ?? activeAccounts,
       mid = mid,
       sections = [
         for (final source in FolderSource.values)
           ProfileFolders(source, mid, read),
       ];

  final int mid;
  final AccountSelection _accounts;
  final Future<LoadingState<List<SpaceFavData>?>> Function({
    required int mid,
    CancelToken? token,
  })
  fetch;
  final List<ProfileFolders> sections;

  @override
  void initialize() {
    super.initialize();
    _accounts.mainRevision.addListener(_restart);
    queryData();
  }

  void _restart() {
    for (final section in sections) {
      section.expanded.value = true;
    }
    onReload();
  }

  @override
  Future<void> onRefresh() {
    for (final section in sections) {
      section.invalidate();
    }
    return super.onRefresh();
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<List<SpaceFavData>?> response,
  ) {
    final visible = <ProfileFolders>[];
    final data = response.response;
    if (data != null) {
      for (final (index, item) in data.take(sections.length).indexed) {
        final section = sections[index]..reset(item);
        visible.add(section);
      }
    }
    loadingState.value = Success(visible);
    return true;
  }

  @override
  Future<LoadingState<List<SpaceFavData>?>> customGetData() =>
      fetch(mid: mid, token: pageRead.token);

  @override
  void release() {
    _accounts.mainRevision.removeListener(_restart);
    for (final section in sections) {
      section.close();
    }
    super.release();
  }
}
