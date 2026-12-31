import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart'
    show MultiSelectMixin, RemovableSelection;
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/session.dart';
import 'package:pilinarafuture/state/signals.dart';

/// 离线缓存首页的多选态与删除。
///
/// 分组结果由 [DownloadLibraryService] 持有，这里不再自己算，避免出现第二份
/// 需要在删除后同步的分组数据。
class DownloadController extends ViewModel
    with MultiSelectMixin<DownloadSeasonInfo>
    implements RemovableSelection<DownloadSeasonInfo> {
  DownloadController(DownloadSession session, this._confirm)
    : libraryService = session.library,
      folderService = session.folders;
  final DownloadLibraryService libraryService;
  final DownloadFolderService folderService;
  final Future<bool> Function(List<DownloadPageInfo> pages) _confirm;

  ListSignal<DownloadSeasonInfo> get seasons => libraryService.seasons;

  ListSignal<DownloadFolder> get folders => folderService.folders;

  @override
  List<DownloadSeasonInfo> get list => seasons;

  @override
  void onRemove() {
    final checked = allChecked.toList();
    if (checked.isEmpty) {
      return;
    }
    _confirm([for (final season in checked) ...season.pages]).then((deleted) {
      if (deleted && !disposed) handleSelect();
    });
  }
}
