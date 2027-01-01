import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/dynamics/presentation/ballot.dart';
import 'package:pilinarafuture/features/interactions/application/item_actions.dart';
import 'package:pilinarafuture/features/interactions/presentation/item_action_builder.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve/data.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

final _reservations = ItemActions<(String, int?), Reserve>();

Widget? addWidget(
  BuildContext context, {
  required TextLinks links,
  required int floor,
  required ThemeData theme,
  required Object idStr,
  required DynamicAddModel additional,
}) {
  final type = additional.type;
  late final Color bgColor = floor == 1
      ? theme.dividerColor.withValues(alpha: 0.08)
      : theme.colorScheme.surface;
  late final borderRadius = floor == 1 ? null : Style.mdRadius;
  Widget? child;
  try {
    switch (type) {
      // 转发的投稿
      case 'ADDITIONAL_TYPE_UGC' when (additional.ugc != null):
        final ugc = additional.ugc!;
        final flight = VideoCardFlight(context, ugc.cover);
        child = InkWell(
          borderRadius: borderRadius,
          onTap: flight.tap(
            ugc.jumpUrl == null ? null : () => nav.links.routeUrl(ugc.jumpUrl!),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                flight.cover(
                  NetworkImgLayer(width: 120, height: 75, src: ugc.cover),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ugc.title!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ugc.descSecond!,
                        style: TextStyle(
                          color: theme.colorScheme.outline,
                          fontSize: theme.textTheme.labelMedium!.fontSize,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

      case 'ADDITIONAL_TYPE_RESERVE' when (additional.reserve != null):
        final reserve = additional.reserve!;
        if (reserve.state != -1 && reserve.title != null) {
          child = ItemActionBuilder(
            actions: _reservations,
            id: (idStr.toString(), reserve.rid),
            model: reserve,
            builder: (_, action) => LinkBuilder(
              linkOwner: reserve,
              builder: (context, rowLinks) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reserve.title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1),
                          Text.rich(
                            TextSpan(
                              style: TextStyle(
                                color: theme.colorScheme.outline,
                                fontSize: 13,
                              ),
                              children: [
                                if (reserve.desc1?.text?.isNotEmpty == true)
                                  TextSpan(text: reserve.desc1!.text),
                                if (reserve.desc2?.text?.isNotEmpty == true)
                                  TextSpan(text: '    ${reserve.desc2!.text}'),
                                if (reserve.desc3?.text?.isNotEmpty ==
                                    true) ...[
                                  const TextSpan(text: '\n'),
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Icon(
                                      size: 17,
                                      Icons.card_giftcard,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' ${reserve.desc3!.text}',
                                    style: TextStyle(
                                      color: theme.colorScheme.primary,
                                    ),
                                    recognizer: reserve.desc3!.jumpUrl == null
                                        ? null
                                        : (rowLinks.tap()
                                            ..onTap = () {
                                              nav.open<void>(
                                                RouteId.webview,
                                                parameters: {
                                                  'url':
                                                      reserve.desc3!.jumpUrl!,
                                                },
                                              );
                                            }),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reserve.button != null) ...[
                      const SizedBox(width: 10),
                      Builder(
                        builder: (context) {
                          final btn = reserve.button!;
                          final isReserved = btn.status == btn.type;
                          final bool canJump = btn.jumpUrl?.isNotEmpty == true;
                          return FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              foregroundColor: canJump
                                  ? null
                                  : isReserved
                                  ? theme.colorScheme.onSurface.withValues(
                                      alpha: 0.38,
                                    )
                                  : null,
                              backgroundColor: canJump
                                  ? null
                                  : isReserved
                                  ? theme.colorScheme.onSurface.withValues(
                                      alpha: 0.12,
                                    )
                                  : null,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: canJump
                                ? () => nav.links.routeUrl(btn.jumpUrl!)
                                : btn.disable == 1
                                ? null
                                : () => action.run<DynReserveData>(
                                    send: () => DynamicsHttp.dynReserve(
                                      reserveId: reserve.rid,
                                      curBtnStatus: btn.status,
                                      dynamicIdStr: idStr,
                                      reserveTotal: reserve.reserveTotal,
                                    ),
                                    apply: (row, update) {
                                      if (update.descUpdate != null) {
                                        row.desc2?.text = update.descUpdate;
                                      }
                                      if (update.reserveUpdate != null) {
                                        row.reserveTotal = update.reserveUpdate;
                                      }
                                      if (update.finalBtnStatus != null) {
                                        row.button?.status =
                                            update.finalBtnStatus;
                                      }
                                    },
                                    feedback: (res) {
                                      if (!res.isSuccess) res.toast();
                                    },
                                  ),
                            child: Text(
                              btn.jumpText ??
                                  (isReserved
                                      ? btn.checkText
                                      : btn.uncheckText) ??
                                  '',
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }

      case 'ADDITIONAL_TYPE_UPOWER_LOTTERY'
          when (additional.upowerLottery != null):
        final content = additional.upowerLottery!;
        child = InkWell(
          borderRadius: borderRadius,
          onTap: content.jumpUrl == null
              ? null
              : () => nav.links.routeUrl(content.jumpUrl!),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    spacing: 2,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (content.title?.isNotEmpty == true)
                        Text(content.title!),
                      if (content.hint?.text?.isNotEmpty == true)
                        Text(
                          content.hint!.text!,
                          style: TextStyle(
                            color: theme.colorScheme.outline,
                            fontSize: 13,
                          ),
                        ),
                      if (content.desc?.text?.isNotEmpty == true)
                        Text.rich(
                          TextSpan(
                            children: [
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(
                                  size: 17,
                                  Icons.card_giftcard,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              TextSpan(
                                text: ' ${content.desc!.text!}',
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontSize: 13,
                                ),
                                recognizer: content.desc!.jumpUrl == null
                                    ? null
                                    : (links.tap()
                                        ..onTap = () {
                                          nav.open<void>(
                                            RouteId.webview,
                                            parameters: {
                                              'url': content.desc!.jumpUrl!,
                                            },
                                          );
                                        }),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (content.button != null) ...[
                  const SizedBox(width: 10),
                  FilledButton.tonal(
                    onPressed: content.button!.jumpUrl == null
                        ? null
                        : () => nav.links.routeUrl(
                            content.button!.jumpUrl!,
                          ),
                    style: FilledButton.styleFrom(
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: const VisualDensity(
                        horizontal: -2,
                        vertical: -3,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      content.button!.jumpStyle?.text ??
                          content.button!.check?.text ??
                          '',
                    ),
                  ),
                ],
              ],
            ),
          ),
        );

      // 商品
      case 'ADDITIONAL_TYPE_GOODS' when (additional.goods != null):
        final content = additional.goods!;
        if (content.items?.isNotEmpty == true) {
          child = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: content.items!.map((e) {
              return InkWell(
                borderRadius: borderRadius,
                onTap: () => nav.links.routeUrl(e.jumpUrl!),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      if (e.cover?.isNotEmpty == true) ...[
                        NetworkImgLayer(
                          width: 45,
                          height: 45,
                          src: e.cover,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(6),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (e.price?.isNotEmpty == true)
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${e.price}',
                                      style: TextStyle(
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                    TextSpan(
                                      text: tr(
                                        'pages.dynamics.widgets.additional_panel.text_7c6024e4',
                                      ),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (e.jumpDesc?.isNotEmpty == true) ...[
                        const SizedBox(width: 10),
                        FilledButton.tonal(
                          onPressed: () => nav.links.routeUrl(e.jumpUrl!),
                          style: FilledButton.styleFrom(
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(6),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            visualDensity: const VisualDensity(
                              horizontal: -2,
                              vertical: -3,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(e.jumpDesc!),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        }

      case 'ADDITIONAL_TYPE_VOTE' when (additional.vote != null):
        final vote = additional.vote!;
        child = InkWell(
          borderRadius: borderRadius,
          onTap: () => showVoteDialog(
            context,
            vote.voteId!,
            dynamicId: idStr is int
                ? idStr
                : idStr is String
                ? int.parse(idStr)
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: floor == 1
                        ? theme.colorScheme.surface
                        : theme.dividerColor.withValues(alpha: 0.08),
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  width: 70,
                  height: 50,
                  child: Icon(
                    Icons.bar_chart_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (vote.title case final title?)
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        tr(
                          'pages.dynamics.widgets.additional_panel.text_9d9ec405',
                          [NumUtils.numFormat(vote.joinNum)],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.tonal(
                  onPressed: () => showVoteDialog(
                    context,
                    vote.voteId!,
                    dynamicId: idStr is int
                        ? idStr
                        : idStr is String
                        ? int.parse(idStr)
                        : null,
                  ),
                  style: FilledButton.styleFrom(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(6)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: const VisualDensity(
                      horizontal: -2,
                      vertical: -3,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    tr('pages.dynamics.widgets.additional_panel.text_61ba7ff0'),
                  ),
                ),
              ],
            ),
          ),
        );

      case 'ADDITIONAL_TYPE_COMMON' when (additional.common != null):
        final content = additional.common!;
        child = InkWell(
          borderRadius: borderRadius,
          onTap: content.jumpUrl == null
              ? null
              : () => nav.links.routeUrl(content.jumpUrl!),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (content.cover?.isNotEmpty == true) ...[
                  NetworkImgLayer(
                    width: 45,
                    height: 45,
                    src: content.cover,
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    spacing: 2,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (content.title?.isNotEmpty == true)
                        Text(content.title!),
                      if (content.desc1?.isNotEmpty == true)
                        Text(
                          content.desc1!,
                          style: TextStyle(
                            color: theme.colorScheme.outline,
                            fontSize: 13,
                          ),
                        ),
                      if (content.desc2?.isNotEmpty == true)
                        Text(
                          content.desc2!,
                          style: TextStyle(
                            color: theme.colorScheme.outline,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                if (content.button?.jumpUrl?.isNotEmpty == true) ...[
                  const SizedBox(width: 10),
                  FilledButton.tonal(
                    onPressed: () =>
                        nav.links.routeUrl(content.button!.jumpUrl!),
                    style: FilledButton.styleFrom(
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: const VisualDensity(
                        horizontal: -2,
                        vertical: -3,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(content.button!.jumpStyle?.text ?? ''),
                  ),
                ],
              ],
            ),
          ),
        );

      case 'ADDITIONAL_TYPE_MATCH' when (additional.match != null):
        final content = additional.match!;
        Widget teamItem(TTeam team, Alignment alignment, EdgeInsets padding) {
          return Expanded(
            child: Align(
              alignment: alignment,
              child: Padding(
                padding: padding,
                child: Column(
                  spacing: 5,
                  mainAxisSize: .min,
                  children: [
                    NetworkImgLayer(
                      type: .emote,
                      width: 30,
                      height: 30,
                      src: team.pic,
                    ),
                    Text(
                      maxLines: 1,
                      overflow: .ellipsis,
                      team.name!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        Widget? title;
        if (content.matchInfo?.title?.isNotEmpty == true) {
          title = Text(
            content.matchInfo!.title!,
            style: const TextStyle(fontSize: 13),
          );
        }
        if (content.matchInfo?.subTitle?.isNotEmpty == true) {
          title = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?title,
              Text(
                content.matchInfo!.subTitle!,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          );
        }
        child = InkWell(
          borderRadius: borderRadius,
          onTap: content.jumpUrl == null
              ? null
              : () => nav.links.routeUrl(content.jumpUrl!),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                ?title,
                if (content.matchInfo?.leftTeam != null)
                  teamItem(
                    content.matchInfo!.leftTeam!,
                    Alignment.centerRight,
                    const .only(right: 16),
                  ),
                Column(
                  children: [
                    if (content.matchInfo?.centerTop?.isNotEmpty == true)
                      Container(
                        height: 35,
                        alignment: Alignment.center,
                        child: Text(
                          content.matchInfo!.centerTop!.join(' '),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    if (content.matchInfo?.centerBottom?.isNotEmpty == true)
                      Text(
                        content.matchInfo!.centerBottom!,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                  ],
                ),
                if (content.matchInfo?.rightTeam != null)
                  teamItem(
                    content.matchInfo!.rightTeam!,
                    Alignment.centerLeft,
                    const .only(left: 16),
                  ),
                if (content.button case final button?)
                  FilledButton.tonal(
                    onPressed: () => nav.links.routeUrl(button.jumpUrl!),
                    style: FilledButton.styleFrom(
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: const VisualDensity(
                        horizontal: -2,
                        vertical: -3,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(button.jumpStyle?.text ?? ''),
                  ),
              ],
            ),
          ),
        );
    }
    if (child != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Material(
          borderRadius: borderRadius,
          color: bgColor,
          child: child,
        ),
      );
    } else {
      return null;
    }
  } catch (e) {
    return Padding(
      padding: const .all(12),
      child: SelectionText(
        tr('pages.dynamics.widgets.additional_panel.selectiontext_94c64fa3', [
          idStr,
          type,
          e,
        ]),
      ),
    );
  }
}
