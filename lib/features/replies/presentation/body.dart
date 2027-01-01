import 'package:fixnum/fixnum.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/emote_tooltip.dart';
import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/text_ellipsis/text_ellipsis.dart';
import 'package:pilinarafuture/common/widgets/text_more/text_more.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/features/replies/application/message.dart';
import 'package:pilinarafuture/features/replies/presentation/appearance.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo, ReplyControl, Content, Url;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

final class ReplyBody extends StatefulWidget {
  const ReplyBody({
    required this.content,
    required this.control,
    required this.vote,
    this.playback,
    this.preview,
    this.upMid,
    this.topLevel = false,
    super.key,
  });
  final Content content;
  final ReplyControl control;
  final ReplyPlayback? playback;
  final bool topLevel;
  final ReplyInfo? preview;
  final Int64? upMid;
  final void Function(BuildContext, int) vote;
  @override
  State<ReplyBody> createState() => _ReplyBodyState();
}

class _ReplyBodyState extends State<ReplyBody> {
  List<NoDeadlineTapGestureRecognizer>? _links;

  NoDeadlineTapGestureRecognizer _tap() {
    final recognizer = NoDeadlineTapGestureRecognizer(debugOwner: this);
    (_links ??= []).add(recognizer);
    return recognizer;
  }

  void _releaseLinks() {
    final links = _links;
    if (links == null) return;
    for (final link in links) {
      link.dispose();
    }
    links.clear();
  }

  @override
  void dispose() {
    _releaseLinks();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _releaseLinks();
    final colorScheme = ColorScheme.of(context);
    final content = widget.content;
    final replyControl = widget.control;
    final upMid = widget.upMid;
    if (widget.preview case final childReply?) {
      return TextEllipsis.rich(
        style: TextStyle(
          height: 1.6,
          fontSize: 14,
          color: colorScheme.onSurface.withValues(alpha: 0.85),
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 2,
        TextSpan(
          children: [
            TextSpan(
              text: remarkedName(
                childReply.member.mid.toInt(),
                childReply.member.name,
              ),
              style: TextStyle(color: colorScheme.primary),
              recognizer: _tap()
                ..onTap = () {
                  feedBack();
                  nav.space(childReply.member.mid);
                },
            ),
            if (childReply.mid == upMid) ...[
              const TextSpan(text: ' '),
              const WidgetSpan(
                alignment: .middle,
                child: PBadge(
                  text: 'UP',
                  size: .small,
                  isStack: false,
                  fontSize: 9,
                  textScaleFactor: 1,
                ),
              ),
              const TextSpan(text: ' '),
            ],
            if (childReply.root == childReply.parent)
              const TextSpan(text: ': ')
            else if (childReply.mid != upMid)
              const TextSpan(text: ' '),
            _buildMessage(
              context,
              colorScheme,
              childReply.content,
              childReply.replyControl,
            ),
          ],
        ),
      );
    }
    return TextMore.rich(
      primary: colorScheme.primary,
      style: const TextStyle(height: 1.75, fontSize: 14),
      maxLines: widget.topLevel ? ReplyDisplay.of(context).lines : null,
      TextSpan(
        children: [
          if (replyControl.isUpTop) ...[
            const WidgetSpan(
              alignment: .middle,
              child: PBadge(
                text: 'TOP',
                size: .small,
                isStack: false,
                type: .line_primary,
                fontSize: 9,
                textScaleFactor: 1,
              ),
            ),
            const TextSpan(text: ' '),
          ],
          _buildMessage(
            context,
            colorScheme,
            content,
            replyControl,
          ),
        ],
      ),
    );
  }

  InlineSpan _buildMessage(
    BuildContext context,
    ColorScheme colorScheme,
    Content content,
    ReplyControl replyControl,
  ) {
    final List<InlineSpan> spanChildren = <InlineSpan>[];
    bool hasNote = false;

    late final wordLinks = ReplyDisplay.of(context).wordLinks;

    void addPlainTextSpan(String str) {
      spanChildren.add(TextSpan(text: str));
    }

    void addUrl(String matchStr, Url url) {
      if (url.extra.isWordSearch && !wordLinks) {
        addPlainTextSpan(matchStr);
        return;
      }
      final isCv = url.clickReport.startsWith('{"cvid');
      if (isCv) {
        hasNote = true;
      }
      final children = [
        if (!isCv && url.hasPrefixIcon())
          WidgetSpan(
            child: CachedNetworkImage(
              height: 19,
              memCacheHeight: 19.cacheSize(context),
              color: colorScheme.primary,
              imageUrl: thumbnailUrl(url.prefixIcon),
              placeholder: (_, _) => const SizedBox.shrink(),
            ),
          ),
        TextSpan(
          text: isCv
              ? tr('pages.video.reply.widgets.reply_item_grpc.text_c69f1570')
              : url.title,
          style: TextStyle(color: colorScheme.primary),
          recognizer: _tap()
            ..onTap = () {
              if (url.appUrlSchema.isEmpty) {
                if (RegExp(
                  r'^(av|bv)',
                  caseSensitive: false,
                ).hasMatch(matchStr)) {
                  final ids = IdUtils.matchAvorBv(input: matchStr);
                  if (ids.isNotEmpty) {
                    nav.links.video(ids.av, ids.bv, showDialog: false);
                  } else {
                    SmartDialog.showToast(tr('links.unknown'));
                  }
                } else {
                  RegExpMatch? match = RegExp(
                    r'^cv(\d+)$|/read/cv(\d+)|note-app/view\?cvid=(\d+)',
                    caseSensitive: false,
                  ).firstMatch(matchStr);
                  String? cvid =
                      match?.group(1) ?? match?.group(2) ?? match?.group(3);
                  if (cvid != null) {
                    nav.open(
                      RouteId.articlePage,
                      parameters: {'id': cvid, 'type': 'read'},
                    );
                    return;
                  }
                  openLink(matchStr);
                }
              } else {
                if (url.extra.isWordSearch) {
                  nav.results(url.title);
                } else {
                  openLink(matchStr);
                }
              }
            },
        ),
      ];
      if (isCv) {
        spanChildren.insertAll(0, children);
      } else {
        spanChildren.addAll(children);
      }
    }

    // 分割文本并处理每个部分
    for (final (kind, token) in ReplyMessage.parse(content)) {
      final matchStr = kind == ReplyPart.timestamp
          ? token.replaceAll('：', ':')
          : token;
      switch (kind) {
        case ReplyPart.plain:
          addPlainTextSpan(matchStr);
        case ReplyPart.emote:
          final emote = content.emotes[matchStr]!;
          final size = emote.size.toInt() * 20.0;
          final url = emote.hasWebpUrl()
              ? emote.webpUrl
              : emote.hasGifUrl()
              ? emote.gifUrl
              : emote.url;
          spanChildren.add(
            WidgetSpan(
              child: emoteTooltipBuilder(
                url: url,
                emote: matchStr,
                triggerMode: .tap,
                jumpUrl: emote.hasJumpUrl() ? emote.jumpUrl : null,
                colorScheme: colorScheme,
                child: NetworkImgLayer(
                  src: url,
                  type: .emote,
                  width: size,
                  height: size,
                ),
              ),
            ),
          );
        case ReplyPart.mention:
          final name = matchStr.substring(1);
          spanChildren.add(
            TextSpan(
              text: matchStr,
              style: TextStyle(color: colorScheme.primary),
              recognizer: _tap()
                ..onTap = () => nav.space(content.atNameToMid[name]),
            ),
          );
        case ReplyPart.vote:
          spanChildren.add(
            TextSpan(
              text: tr(
                'pages.video.reply.widgets.reply_item_grpc.text_30571325',
                [content.vote.title],
              ),
              style: TextStyle(color: colorScheme.primary),
              recognizer: _tap()
                ..onTap = () => widget.vote(context, content.vote.id.toInt()),
            ),
          );
        case ReplyPart.timestamp:
          final seconds = ReplyMessage.seconds(matchStr);
          final player = widget.playback;
          final isValid =
              player != null && seconds != null && player.accepts(seconds);
          spanChildren.add(
            TextSpan(
              text: isValid ? ' $matchStr ' : matchStr,
              style: isValid ? TextStyle(color: colorScheme.primary) : null,
              recognizer: isValid
                  ? (_tap()
                      ..onTap = () {
                        try {
                          if (!player.jump(seconds)) return;
                          SmartDialog.showToast(
                            tr(
                              'pages.video.reply.widgets.reply_item_grpc.showtoast_2b5cb06a',
                              [matchStr],
                            ),
                          );
                        } catch (e) {
                          SmartDialog.showToast(
                            tr(
                              'pages.video.reply.widgets.reply_item_grpc.showtoast_8a6d0c77',
                              [e],
                            ),
                          );
                        }
                      })
                  : null,
            ),
          );
        case ReplyPart.reference:
          addUrl(matchStr, content.urls[matchStr]!);
        case ReplyPart.topic:
          final topic = matchStr.substring(1, matchStr.length - 1);
          spanChildren.add(
            TextSpan(
              text: matchStr,
              style: TextStyle(color: colorScheme.primary),
              recognizer: _tap()
                ..onTap = () {
                  nav.results(topic);
                },
            ),
          );
        case ReplyPart.url:
          spanChildren.add(
            TextSpan(
              text: matchStr,
              style: TextStyle(color: colorScheme.primary),
              recognizer: _tap()..onTap = () => openLink(matchStr),
            ),
          );
      }
    }

    if (!hasNote && replyControl.isNote && replyControl.isNoteV2) {
      final Color color;
      NoDeadlineTapGestureRecognizer? recognizer;

      final hasClickUrl = content.richText.note.hasClickUrl();
      if (hasClickUrl || content.richText.opus.hasOpusId()) {
        color = colorScheme.primary;
        recognizer = _tap()
          ..onTap = () => hasClickUrl
              ? nav.links.routeUrl(content.richText.note.clickUrl)
              : nav.open(
                  RouteId.articlePage,
                  parameters: {
                    'id': content.richText.opus.opusId.toString(),
                    'type': 'opus',
                  },
                );
      } else {
        color = colorScheme.secondary;
      }
      spanChildren.insert(
        0,
        TextSpan(
          text: tr('pages.video.reply.widgets.reply_item_grpc.text_c69f1570'),
          style: TextStyle(color: color),
          recognizer: recognizer,
        ),
      );
    }

    return TextSpan(children: spanChildren);
  }
}
