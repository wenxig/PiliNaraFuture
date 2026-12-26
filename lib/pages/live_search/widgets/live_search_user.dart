import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/models/common/image_type.dart';
import 'package:pilinarafuture/models_new/live/live_search/user_item.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:material_ui/material_ui.dart';

class LiveSearchUserItem extends StatelessWidget {
  const LiveSearchUserItem({super.key, required this.item});

  final LiveSearchUserItemModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = TextStyle(fontSize: 13, color: theme.colorScheme.outline);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => PageUtils.toLiveRoom(item.roomid),
        child: Row(
          children: [
            const SizedBox(width: 15),
            NetworkImgLayer(
              src: item.face,
              width: 42,
              height: 42,
              type: ImageType.avatar,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.45,
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.name ?? item.roomid?.toString() ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        if (item.liveStatus == 1) ...[
                          const SizedBox(width: 10),
                          Image.asset(
                            height: 14,
                            cacheHeight: 14.cacheSize(context),
                            Assets.livingRect,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        'pages.live_search.widgets.live_search_user.text_e85f45cb',
                        [
                          item.areaName ?? '',
                          NumUtils.numFormat(item.fansNum ?? 0),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
