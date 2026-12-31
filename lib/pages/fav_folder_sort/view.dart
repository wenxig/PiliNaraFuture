import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/reorder_mixin.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/pages/fav/video/controller.dart';
import 'package:pilinarafuture/pages/fav/video/widgets/item.dart';

class FavFolderSortPage extends StatefulWidget {
  const FavFolderSortPage({super.key, required this.favController});

  final FavController favController;

  @override
  State<FavFolderSortPage> createState() => _FavFolderSortPageState();
}

class _FavFolderSortPageState extends State<FavFolderSortPage>
    with ReorderMixin {
  FavController get _favController => widget.favController;

  late List<FavFolderInfo> sortList = List<FavFolderInfo>.from(
    _favController.loadingState.value.data!,
  );

  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.fav_folder_sort.view.text_b1faafe3')),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : () async {
                    if (_saving) return;
                    setState(() => _saving = true);
                    try {
                      final res = await FavHttp.sortFavFolder(
                        sort: sortList.map((item) => item.id).join(','),
                      );
                      if (_favController.disposed) return;
                      if (res.isSuccess) {
                        SmartDialog.showToast(
                          tr('pages.fav_folder_sort.view.showtoast_3082ee02'),
                        );
                        _favController.loadingState.value = Success(sortList);
                        if (context.mounted) {
                          finishRoute(context);
                        }
                      } else {
                        res.toast();
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
            child: Text(tr('pages.fav_folder_sort.view.text_c0b3fbff')),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AbsorbPointer(absorbing: _saving, child: _buildBody),
          ),
          if (_saving) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  void onReorderItem(int oldIndex, int newIndex) {
    if (_saving) return;
    if (oldIndex == 0 || newIndex == 0) {
      SmartDialog.showToast(
        tr('pages.fav_folder_sort.view.showtoast_7d761df0'),
      );
      return;
    }

    sortList.insert(newIndex, sortList.removeAt(oldIndex));

    setState(() {});
  }

  Widget get _buildBody {
    return ReorderableListView.builder(
      onReorderItem: onReorderItem,
      proxyDecorator: proxyDecorator,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: sortList.length,
      padding:
          MediaQuery.viewPaddingOf(context).copyWith(top: 0) +
          const EdgeInsets.only(bottom: 100),
      itemBuilder: (context, index) {
        final item = sortList[index];
        final key = item.id.toString();
        return SizedBox(
          key: Key(key),
          height: 110,
          child: FavVideoItem(
            heroTag: key,
            item: item,
            onLongPress: index == 0
                ? () => SmartDialog.showToast(
                    tr('pages.fav_folder_sort.view.showtoast_7d761df0'),
                  )
                : null,
          ),
        );
      },
    );
  }
}
