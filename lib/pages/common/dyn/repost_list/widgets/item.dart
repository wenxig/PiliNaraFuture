import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/emote_tooltip.dart';
import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/dynamics/presentation/ballot.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show
        DynamicItem,
        ModuleAuthor,
        ModuleDesc,
        Description,
        ModuleOpusSummary,
        TextNode;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';

class DynRepostItem extends LinkedContent {
  const DynRepostItem({super.key, required this.item});

  final DynamicItem item;

  @override
  Object get linkOwner => item;

  @override
  Widget buildContent(BuildContext context, TextLinks links) {
    ModuleAuthor? moduleAuthor;
    ModuleOpusSummary? moduleOpusSummary = item.extend.hasOpusSummary()
        ? item.extend.opusSummary
        : null;
    ModuleDesc? moduleDesc;

    for (final module in item.modules) {
      switch (module.moduleType) {
        case .module_author:
          moduleAuthor = module.moduleAuthor;
        case .module_opus_summary:
          moduleOpusSummary ??= module.moduleOpusSummary;
        case .module_desc:
          moduleDesc = module.moduleDesc;
        default:
      }
    }

    if (moduleAuthor == null) {
      return const SizedBox.shrink();
    }

    final colorScheme = ColorScheme.of(context);

    final author = moduleAuthor.author;

    // print(moduleOpusSummary.runtimeType);

    void pushMember() => nav.space(author.mid);

    return Material(
      type: .transparency,
      child: InkWell(
        onTap: () {
          // Utils.copyJson(item.toProto3Json());
          // return;
          openDynamicById(id: item.extend.dynIdStr);
        },
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Padding(
              padding: const .symmetric(horizontal: 12, vertical: 10),
              child: Row(
                spacing: 12,
                crossAxisAlignment: .start,
                children: [
                  PendantAvatar(
                    mid: author.mid,
                    author.face,
                    size: 34,
                    badgeSize: 14,
                    pendantImage: author.hasPendant()
                        ? author.pendant.image
                        : null,
                    vipStatus: author.hasVip() ? author.vip.status : null,
                    officialType: author.hasOfficial()
                        ? author.official.type
                        : null,
                    onTap: pushMember,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        PressTarget(
                          behavior: .translucent,
                          onTap: pushMember,
                          child: Row(
                            mainAxisSize: .min,
                            spacing: 6,
                            children: [
                              Flexible(
                                child: Text(
                                  author.name,
                                  maxLines: 1,
                                  overflow: .ellipsis,
                                  style: TextStyle(
                                    color:
                                        (author.vip.status > 0 &&
                                            author.vip.type == 2)
                                        ? colorScheme.vipColor
                                        : colorScheme.outline,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              BiliUtils.levelPicture(
                                author.level.toInt(),
                                isSeniorMember: author.isSeniorMember == 1,
                                height: 11,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          moduleAuthor.ptimeLabelText,
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.outline,
                          ),
                        ),
                        if (moduleOpusSummary != null) ...[
                          const SizedBox(height: 6),
                          Text.rich(
                            style: const TextStyle(height: 1.75),
                            TextSpan(
                              children: _parseSummary(
                                links,
                                context,
                                colorScheme,
                                moduleOpusSummary.summary.text.nodes,
                              ),
                            ),
                          ),
                        ] else if (moduleDesc != null) ...[
                          const SizedBox(height: 6),
                          Text.rich(
                            style: const TextStyle(height: 1.75),
                            TextSpan(
                              children: _parseDesc(
                                links,
                                colorScheme,
                                moduleDesc.desc,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              indent: 60,
              endIndent: 15,
              height: 0.3,
              color: colorScheme.outline.withValues(alpha: 0.08),
            ),
          ],
        ),
      ),
    );
  }
}

List<InlineSpan> _parseSummary(
  TextLinks links,
  BuildContext context,
  ColorScheme colorScheme,
  List<TextNode> nodes,
) {
  final children = <InlineSpan>[];
  for (final e in nodes) {
    switch (e.nodeType) {
      case .EMOTE when e.hasEmote():
        final emote = e.emote;
        final emoteSize = emote.emoteWidth;
        final size =
            (emoteSize.hasEmojiSize() ? emoteSize.emojiSize : 1) * 20.0;
        children.add(
          WidgetSpan(
            child: emoteTooltipBuilder(
              triggerMode: .tap,
              url: emote.emoteUrl,
              emote: emote.rawText.words,
              colorScheme: colorScheme,
              child: NetworkImgLayer(
                src: emote.emoteUrl,
                width: size,
                height: size,
                type: .emote,
              ),
            ),
          ),
        );

      default:
        if (e.hasLink()) {
          final link = e.link;
          switch (link.linkTypeEnum) {
            case .REPOST_PIC_DYN_URL || .REPOST_PIC_URL when link.hasLinkPics():
              final pics = link.linkPics;
              children
                ..add(const TextSpan(text: '\n'))
                ..add(
                  WidgetSpan(
                    child: ImageGridView(
                      picArr: pics.items
                          .map(
                            (e) => ImageModel(
                              url: e.src,
                              width: e.width.toInt(),
                              height: e.height.toInt(),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                );

            case .VOTE when link.hasBizId():
              children
                ..add(
                  WidgetSpan(
                    alignment: .middle,
                    child: Icon(
                      size: 20,
                      Icons.bar_chart_rounded,
                      color: colorScheme.primary,
                    ),
                  ),
                )
                ..add(
                  TextSpan(
                    text: tr(
                      'pages.common.dyn.repost_list.widgets.item.text_8bec721b',
                      [e.rawText],
                    ),
                    style: TextStyle(color: colorScheme.primary),
                    recognizer: (links.tap()
                      ..onTap = () => showVoteDialog(
                        context,
                        int.tryParse(link.bizId) ?? -1,
                      )),
                  ),
                );

            default:
              switch (link.linkTypeEnum) {
                case .URL:
                  children.add(
                    WidgetSpan(
                      alignment: .middle,
                      child: Icon(
                        Icons.link,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                    ),
                  );

                case .OGV_SS || .OGV_EP:
                  children.add(
                    WidgetSpan(
                      alignment: .middle,
                      child: Icon(
                        Icons.play_circle_outline_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                    ),
                  );

                default:
              }
              children.add(
                TextSpan(
                  text: link.hasShowText() ? link.showText.words : e.rawText,
                  style: TextStyle(color: colorScheme.primary),
                  recognizer: (links.tap()
                    ..onTap = () => nav.links.routeUrl(link.link)),
                ),
              );
          }
        } else {
          children.add(TextSpan(text: e.rawText));
        }
    }
  }
  return children;
}

List<InlineSpan> _parseDesc(
  TextLinks links,
  ColorScheme colorScheme,
  List<Description> desc,
) {
  final children = <InlineSpan>[];
  for (final e in desc) {
    switch (e.type) {
      case .desc_type_emoji:
        final size = (e.hasEmojiSize() ? e.emojiSize : 1) * 20.0;
        children.add(
          WidgetSpan(
            child: emoteTooltipBuilder(
              url: e.uri,
              emote: e.text,
              triggerMode: .tap,
              colorScheme: colorScheme,
              child: NetworkImgLayer(
                src: e.uri,
                width: size,
                height: size,
                type: .emote,
              ),
            ),
          ),
        );
      default:
        final hasUri = e.hasUri();
        children.add(
          TextSpan(
            text: e.text,
            style: hasUri ? TextStyle(color: colorScheme.primary) : null,
            recognizer: hasUri
                ? (links.tap()..onTap = () => nav.links.routeUrl(e.uri))
                : null,
          ),
        );
    }
  }
  return children;
}
