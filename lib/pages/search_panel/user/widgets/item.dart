import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/route_link.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:material_ui/material_ui.dart';

class SearchUserItem extends StatelessWidget {
  const SearchUserItem({super.key, required this.item});

  final SearchUserItemModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = TextStyle(
      fontSize: theme.textTheme.labelSmall!.fontSize,
      color: theme.colorScheme.outline,
    );
    return routeLink(
      () => item.mid == null ? null : Targets.member(mid: item.mid!),
      () => nav.space(item.mid),
      (follow) => Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: follow,
          child: Row(
            children: [
              const SizedBox(width: 15),
              PendantAvatar(
                mid: item.mid,
                item.upic,
                size: 42,
                officialType: item.officialVerify?.type,
                liveBottom: -5,
                liveFontSize: 11,
                roomId: item.isLive == 1 ? item.roomId : null,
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
                            child: Text.rich(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        item.uname ??
                                        item.mid?.toString() ??
                                        '—',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  if (remarkOf(item.mid) case final remark?)
                                    TextSpan(
                                      text: '（$remark）',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: ColorScheme.of(context).primary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (item.level != null)
                            BiliUtils.levelPicture(
                              item.level!,
                              isSeniorMember: item.isSeniorMember == 1,
                              height: 11,
                            ),
                        ],
                      ),
                      Text(
                        tr(
                          'pages.search_panel.user.widgets.item.text_fa380225',
                          [
                            NumUtils.numFormat(item.fans),
                            NumUtils.numFormat(item.videos),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                      if (MediaQuery.textScalerOf(context).scale(14) <= 16 &&
                          item.officialVerify?.desc?.isNotEmpty == true)
                        Text(
                          item.officialVerify!.desc!,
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
      ),
    );
  }
}
