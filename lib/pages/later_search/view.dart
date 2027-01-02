import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/favorites/presentation/transfer_dialog.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/later/data.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/pages/common/search/common_search_page.dart';
import 'package:pilinarafuture/pages/later/widgets/video_card_h_later.dart';
import 'package:pilinarafuture/pages/later_search/controller.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/routes/_session/later-search/input.dart';
import 'package:pilinarafuture/settings/settings.dart';

class LaterSearchPage extends StatefulWidget {
  final LaterSearch input;

  const LaterSearchPage({required this.input, super.key});

  @override
  State<LaterSearchPage> createState() => _LaterSearchPageState();
}

class _LaterSearchPageState
    extends CommonSearchPageState<LaterSearchPage, LaterData, LaterItemModel>
    with GridMixin {
  late final enablePlayAll = prefs.read(K.enablePlayAll);

  @override
  late final LaterSearchController controller = own(
    LaterSearchController(widget.input),
  );

  @override
  List<Widget> get multiSelectActions => transferButtons(context, controller);

  @override
  Widget buildList(List<LaterItemModel> list) {
    return SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemBuilder: (context, index) {
        if (index == list.length - 1) {
          controller.onLoadMore();
        }
        final item = list[index];
        return VideoCardHLater(
          index: index,
          videoItem: item,
          ctr: controller,
          onViewLater: (cid) {
            openVideo(
              bvid: item.bvid,
              cid: cid,
              cover: item.pic,
              title: item.title,
              dimension: item.dimension,
              extraArguments: enablePlayAll
                  ? {
                      'oid': item.aid,
                      'sourceType': SourceType.watchLater,
                      'count': controller.count,
                      'favTitle': '稍后再看',
                      'mediaId': controller.mid,
                      'desc': false,
                      'isContinuePlaying': index != 0,
                    }
                  : const {'viewLater': true},
            );
          },
        );
      },
      itemCount: list.length,
    );
  }
}
