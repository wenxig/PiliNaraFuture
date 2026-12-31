import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/pages/share/view.dart' show UserModel;
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:material_ui/material_ui.dart';

class FollowItem extends StatelessWidget {
  final FollowItemModel item;
  final bool isOwner;
  final ValueChanged? afterMod;
  final ValueChanged<UserModel>? onSelect;

  const FollowItem({
    super.key,
    required this.item,
    this.afterMod,
    bool? isOwner,
    this.onSelect,
  }) : isOwner = isOwner ?? false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    Widget? followBtn;
    if (isOwner) {
      final isFollow = item.attribute != -1;
      followBtn = FilledButton.tonal(
        onPressed: () => RequestUtils.actionRelationMod(
          context: context,
          mid: item.mid,
          isFollow: isFollow,
          afterMod: afterMod,
        ),
        style: FilledButton.styleFrom(
          visualDensity: .compact,
          tapTargetSize: .shrinkWrap,
          padding: const .symmetric(horizontal: 15),
          foregroundColor: isFollow ? colorScheme.outline : null,
          backgroundColor: isFollow ? colorScheme.onInverseSurface : null,
        ),
        child: Text(
          isFollow ? tr('profile.followingState') : tr('profile.follow'),
          style: const TextStyle(fontSize: 12),
        ),
      );
    }
    return Material(
      type: .transparency,
      child: InkWell(
        onTap: () {
          if (onSelect != null) {
            onSelect!.call(
              UserModel(
                mid: item.mid,
                name: item.uname ?? 'UID ${item.mid}',
                avatar: item.face ?? '',
                selected: true,
              ),
            );
          } else {
            feedBack();
            nav.space(item.mid);
          }
        },
        child: Padding(
          padding: const .symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              PendantAvatar(
                pendantImage: item.pendantImage,
                mid: item.mid,
                size: 45,
                badgeSize: 14,
                item.face,
                officialType: item.officialVerify?.type,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  spacing: 3,
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      remarkedName(item.mid, item.uname ?? 'UID ${item.mid}'),
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                    if (item.sign != null)
                      Text(
                        item.sign!,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.outline,
                        ),
                      ),
                    if (!GlobalData().remarkReplaceName &&
                        remarkOf(item.mid) != null)
                      Text(
                        tr('pages.follow.widgets.follow_item.text_e8dfcd56', [
                          remarkOf(item.mid),
                        ]),
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
              ?followBtn,
            ],
          ),
        ),
      ),
    );
  }
}
