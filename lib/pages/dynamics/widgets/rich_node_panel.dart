import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/emote_tooltip.dart';
import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/ballot.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart'
    show SourceModel;
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/parse_string.dart';

// 富文本
TextSpan? richNode(
  BuildContext context, {
  required ThemeData theme,
  required TextLinks links,
  required int floor,
  required bool isDetail,
  required bool isSave,
  required DynamicItemModel item,
}) {
  try {
    late final style = TextStyle(color: theme.colorScheme.primary);
    final List<InlineSpan> spanChildren = [];

    final moduleDynamic = item.modules.moduleDynamic;
    final opus = moduleDynamic?.major?.opus;
    List<RichTextNodeItem>? richTextNodes;
    if (moduleDynamic?.desc case final desc?) {
      richTextNodes = desc.richTextNodes;
      if (richTextNodes == null || richTextNodes.isEmpty) {
        return TextSpan(text: desc.text);
      }
    } else if (opus case DynamicOpusModel(:final title, :final summary)) {
      // 动态页面 richTextNodes 层级可能与主页动态层级不同
      richTextNodes = summary?.richTextNodes;
      if (title != null && title.isNotEmpty) {
        if (richTextNodes == null || richTextNodes.isEmpty) {
          return TextSpan(
            text: title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          );
        } else {
          spanChildren.add(
            TextSpan(
              text: '$title\n',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        }
      }
    }

    if (richTextNodes == null || richTextNodes.isEmpty) {
      return null;
    } else {
      for (final i in richTextNodes) {
        switch (i.type) {
          case 'RICH_TEXT_NODE_TYPE_TEXT':
            spanChildren.add(TextSpan(text: i.origText));
            break;
          // 表情
          case 'RICH_TEXT_NODE_TYPE_EMOJI' when (i.emoji != null):
            final size = i.emoji!.size * 20.0;
            Widget child = NetworkImgLayer(
              src: i.emoji!.url,
              type: .emote,
              width: size,
              height: size,
            );
            if (floor == 1 && isDetail && !isSave) {
              child = emoteTooltipBuilder(
                triggerMode: .tap,
                url: i.emoji!.url,
                emote: i.origText,
                jumpUrl: i.emoji!.jumpUrl,
                colorScheme: theme.colorScheme,
                child: child,
              );
            }
            spanChildren.add(WidgetSpan(rawText: i.origText, child: child));
            break;
          // @用户
          case 'RICH_TEXT_NODE_TYPE_AT':
            spanChildren.add(
              TextSpan(
                text: '${spanChildren.isNotEmpty ? ' ' : ''}${i.text}',
                style: style,
                recognizer: links.tap()..onTap = () => nav.space(i.rid),
              ),
            );
            break;
          // 话题
          case 'RICH_TEXT_NODE_TYPE_TOPIC':
            spanChildren.add(
              TextSpan(
                text: i.origText,
                style: style,
                recognizer: links.tap()
                  ..onTap = () => nav.results(
                    i.origText!.substring(1, i.origText!.length - 1),
                  ),
              ),
            );
            break;
          // 网页链接
          case 'RICH_TEXT_NODE_TYPE_WEB':
            final hasLink = i.jumpUrl?.isNotEmpty ?? false;
            spanChildren
              ..add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.link,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
              ..add(
                TextSpan(
                  text: i.text,
                  style: style,
                  recognizer: hasLink
                      ? (links.tap()..onTap = () => openLink(i.jumpUrl!))
                      : null,
                ),
              );
            break;
          // 投票
          case 'RICH_TEXT_NODE_TYPE_VOTE':
            spanChildren
              ..add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    size: 20,
                    Icons.bar_chart_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
              ..add(
                TextSpan(
                  text: tr(
                    'pages.dynamics.widgets.rich_node_panel.text_8bec721b',
                    [i.text],
                  ),
                  style: style,
                  recognizer: links.tap()
                    ..onTap = () => showVoteDialog(
                      context,
                      int.parse(i.rid!),
                      dynamicId: parseIntOrNull(item.basic?.commentIdStr),
                    ),
                ),
              );
            break;
          // 抽奖
          case 'RICH_TEXT_NODE_TYPE_LOTTERY':
            spanChildren
              ..add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.redeem_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
              ..add(
                TextSpan(
                  text: '${i.origText} ',
                  style: style,
                  recognizer: links.tap()
                    ..onTap = () => nav.open<void>(
                      RouteId.webview,
                      parameters: {
                        'url':
                            'https://www.bilibili.com/h5/lottery/result?business_id=${item.idStr}',
                      },
                    ),
                ),
              );
            break;
          case 'RICH_TEXT_NODE_TYPE_GOODS':
            spanChildren
              ..add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
              ..add(
                TextSpan(
                  text: '${i.text} ',
                  style: style,
                  recognizer: i.jumpUrl == null
                      ? null
                      : (links.tap()..onTap = () => openLink(i.jumpUrl!)),
                ),
              );
            break;
          // 投稿
          case 'RICH_TEXT_NODE_TYPE_BV':
            spanChildren
              ..add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.play_circle_outline_outlined,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
              ..add(
                TextSpan(
                  text: '${i.text} ',
                  style: style,
                  recognizer: links.tap()
                    ..onTap = () async {
                      final current = links.begin();
                      try {
                        final res = await resolveVideoPart(
                          bvid: i.rid,
                        );
                        if (!current()) return;
                        final cid = res?.cid;
                        if (cid != null) {
                          openVideo(
                            bvid: i.rid,
                            cid: cid,
                            dimension: res!.dimension,
                            // title: res.title,
                          );
                        }
                      } catch (err) {
                        if (current()) {
                          SmartDialog.showToast(tr('links.unknown'));
                        }
                      }
                    },
                ),
              );
            break;
          case 'RICH_TEXT_NODE_TYPE_VIEW_PICTURE':
            if (i.pics?.isNotEmpty == true) {
              spanChildren
                ..add(const TextSpan(text: '\n'))
                ..add(
                  WidgetSpan(
                    child: ImageGridView(
                      fullScreen: true,
                      picArr: i.pics!
                          .map(
                            (item) => ImageModel(
                              url: item.src ?? '',
                              width: item.width,
                              height: item.height,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                );
            } else {
              spanChildren.add(
                TextSpan(
                  text: i.text,
                  style: style,
                  recognizer: links.tap()
                    ..onTap = () {
                      final current = links.begin();
                      void onView(List<OpusPicModel> list) {
                        if (!current()) return;
                        final images = [
                          for (final image in list)
                            if (image.src case final src? when src.isNotEmpty)
                              SourceModel(url: src),
                        ];
                        if (images.isNotEmpty) showGallery(imgList: images);
                      }

                      if (i.pics?.isNotEmpty == true) {
                        onView(i.pics!);
                        return;
                      }
                      if (i.dynPic?.isNotEmpty == true) {
                        onView(i.dynPic!);
                        return;
                      }

                      DynamicsHttp.dynPic(i.rid).then((res) {
                        if (!current()) return;
                        if (res case Success(:final response)) {
                          if (PlatformUtils.isAndroid) {
                            i.pics = response;
                          } else {
                            i.dynPic = response;
                          }
                          if (response != null && response.isNotEmpty) {
                            onView(response);
                          }
                        } else {
                          res.toast();
                        }
                      });
                    },
                ),
              );
            }
            break;
          case 'RICH_TEXT_NODE_TYPE_OGV_SEASON':
            spanChildren
              ..add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.play_circle_outline_outlined,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
              ..add(
                TextSpan(
                  text: i.text,
                  style: style,
                  recognizer: i.jumpUrl == null
                      ? null
                      : (links.tap()..onTap = () => openLink(i.jumpUrl!)),
                ),
              );
            break;
          default:
            spanChildren.add(
              TextSpan(
                text: i.text,
                style: style,
                recognizer: i.jumpUrl == null
                    ? null
                    : (links.tap()..onTap = () => openLink(i.jumpUrl!)),
              ),
            );
            break;
        }
      }
      if (opus?.redirect == true && item.idStr != null) {
        spanChildren.add(
          TextSpan(
            text: '\n${DynamicOpusModel.redirectText}',
            style: style,
            recognizer: (links.tap()
              ..onTap = () => nav.open<void>(
                RouteId.articlePage,
                parameters: {'id': item.idStr.toString(), 'type': 'opus'},
              )),
          ),
        );
      }
      return TextSpan(
        children: spanChildren,
        style: const TextStyle(height: 1.65),
      );
    }
  } catch (err) {
    if (kDebugMode) {
      debugPrint('Unable to build rich text (${err.runtimeType})');
    }
    final content = item.modules.moduleDynamic;
    final text = content?.desc?.text ?? content?.major?.opus?.summary?.text;
    return text == null ? null : TextSpan(text: text);
  }
}
