import 'dart:async';
import 'dart:io';
import 'dart:math' show max;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide TextField;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/button/toolbar_icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart'
    show RichTextType, RichTextEditingDeltaReplacement;
import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformClampingPhysics;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/png.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/data/commands.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart' show FilePicModel;
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';
import 'package:pilinarafuture/pages/emote/view.dart';
import 'package:pilinarafuture/pages/video/reply_search_item/view.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/latex_to_unicode.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

class ReplyPage extends CommonRichTextPubPage {
  const ReplyPage({
    super.key,
    super.items,
    this.author,
    super.imageLengthLimit,
    super.onSave,
    required this.oid,
    required this.root,
    required this.parent,
    this.playback,
    required this.replyType,
    this.replyItem,
    this.hint,
    this.canUploadPic = true,
    this.mentionItem,
  });

  final int? author;
  final int oid;
  final int root;
  final int parent;
  final ReplyPlayback? playback;
  final int replyType;
  final ReplyInfo? replyItem;
  final String? hint;
  final bool canUploadPic;
  // mention
  final MentionItem? mentionItem;

  @override
  State<ReplyPage> createState() => _ReplyPageState();
}

class _ReplyPageState extends CommonRichTextPubPageState<ReplyPage> {
  @override
  int get openingAuthor => widget.author ?? super.openingAuthor;

  final Signal<bool> _syncToDynamic = signal(false);
  bool _capturing = false;

  final Signal<bool> _latexOn = signal(false);

  @override
  void initTheme() {
    theme = darkVideoPage ? appTheme.darkTheme : Theme.of(context);
  }

  late final darkVideoPage =
      widget.playback?.supportsImages == true && Pref.darkVideoPage;

  @override
  Widget build(BuildContext context) {
    Widget child = ViewSafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            color: theme.colorScheme.surface,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...buildInputView(),
              buildImagePreview(),
              Flexible(child: buildPanelContainer(Colors.transparent)),
            ],
          ),
        ),
      ),
    );
    return darkVideoPage ? Theme(data: theme, child: child) : child;
  }

  @override
  Widget? get customPanel => EmotePanel(onChoose: onChooseEmote);

  Widget buildImagePreview() {
    return SignalBuilder(
      builder: (_) {
        if (imageList.isNotEmpty) {
          return SizedBox(
            height: 85,
            child: ListView.separated(
              scrollDirection: .horizontal,
              padding: const .fromLTRB(15, 0, 15, 10),
              itemCount: imageList.length,
              itemBuilder: (_, index) => buildImage(index, 75),
              separatorBuilder: (_, _) => const SizedBox(width: 10),
            ),
          );
        } else {
          return const SizedBox.shrink();
        }
      },
    );
  }

  List<Widget> buildInputView() {
    return [
      Padding(
        padding: const .only(top: 12, right: 15, left: 15, bottom: 10),
        child: RichTextField(
          key: key,
          controller: editController,
          minLines: 4,
          maxLines: 8,
          autofocus: false,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          focusNode: focusNode,
          decoration: InputDecoration(
            hintText:
                widget.hint ??
                tr('pages.video.reply_new.view.hinttext_ad05a5b9'),
            border: InputBorder.none,
            hintStyle: const TextStyle(fontSize: 14),
          ),
          style: theme.textTheme.bodyLarge,
        ),
      ),
      Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.1)),
      Container(
        height: 52,
        padding: const EdgeInsets.only(left: 12, right: 12),
        child: Row(
          children: [
            emojiBtn,
            if (widget.root == 0) ...[
              const SizedBox(width: 8),
              ToolbarIconButton(
                tooltip: tr('pages.video.reply_new.view.tooltip_d24c10d3'),
                selected: false,
                icon: widget.canUploadPic
                    ? const Icon(Icons.image, size: 22)
                    : const Icon(Icons.image_not_supported, size: 22),
                onPressed: widget.canUploadPic
                    ? pickImages
                    : () => SmartDialog.showToast(
                        tr('pages.video.reply_new.view.showtoast_daf66956'),
                      ),
              ),
            ],
            const SizedBox(width: 8),
            atBtn,
            const SizedBox(width: 8),
            latexBtn,
            const SizedBox(width: 8),
            moreBtn,
            const SizedBox(width: 8),
            SignalBuilder(
              builder: (_) => ToolbarIconButton(
                tooltip: tr('pages.video.reply_new.view.tooltip_b35be29d'),
                onPressed: _syncToDynamic.invert,
                icon: const Icon(
                  CustomIcons.repeat_rounded_rotate_90,
                  size: 22,
                ),
                selected: _syncToDynamic.value,
              ),
            ),
            const Spacer(),
            SignalBuilder(
              builder: (_) => FilledButton.tonal(
                onPressed: canSubmit ? submit : null,
                style: FilledButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(tr('pages.video.reply_new.view.text_edecf0ae')),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget buildMorePanel() {
    double height = (MediaQuery.sizeOf(context).shortestSide >= 600)
        ? 300
        : 170;
    final keyboardHeight = controller.keyboardHeight;
    if (keyboardHeight != 0) {
      height = max(height, keyboardHeight);
    }

    Widget item({
      required VoidCallback onTap,
      required Icon icon,
      required String title,
    }) {
      return PressTarget(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          spacing: 5,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.onInverseSurface,
                  borderRadius: const BorderRadius.all(Radius.circular(6)),
                ),
                alignment: Alignment.center,
                child: icon,
              ),
            ),
            Text(
              title,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      );
    }

    final isRoot = widget.root == 0;
    final color = theme.colorScheme.onSurfaceVariant;
    const gridDelegate = CaptionGridDelegate(
      maxCrossAxisExtent: 65,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      captionExtent: 25,
    );

    return SizedBox(
      height: height,
      child: GridView(
        physics: platformClampingPhysics,
        padding: const EdgeInsets.only(left: 12, bottom: 12, right: 12),
        gridDelegate: gridDelegate,
        children: [
          item(
            onTap: () async {
              final ({String title, String url})? res =
                  await openPage<({String title, String url})>(
                    context,
                    (_) => ReplySearchPage(
                      type: widget.replyType,
                      oid: widget.oid,
                    ),
                  );
              if (mounted && res != null) {
                onInsertText(
                  '${res.title} ',
                  RichTextType.common,
                  rawText: '${res.url} ',
                );
              }
            },
            icon: Icon(Icons.post_add, size: 28, color: color),
            title: tr('pages.video.reply_new.view.title_9bac27ee'),
          ),
          if (widget.playback case final controls?) ...[
            item(
              onTap: () {
                final time = controls.timestamp;
                if (time == null) return;
                onInsertText(
                  ' ${DurationUtils.formatDuration(time.inSeconds)} ',
                  RichTextType.common,
                );
              },
              icon: Icon(Icons.my_location, size: 28, color: color),
              title: tr('pages.video.reply_new.view.title_7dbd24c9'),
            ),
            if (isRoot && widget.canUploadPic && controls.supportsImages)
              item(
                onTap: () async {
                  if (imageList.length >= limit) {
                    SmartDialog.showToast(
                      tr('pages.video.reply_new.view.showtoast_75fb5435', [
                        limit,
                      ]),
                    );
                    return;
                  }
                  if (_capturing || submitting || !confirmAuthor()) return;
                  _capturing = true;
                  try {
                    final bytes = await encodePng(
                      await controls.capture(),
                      dispose: true,
                    );
                    if (bytes == null ||
                        !ownsEditor ||
                        submitting ||
                        !controls.active()) {
                      return;
                    }
                    final file = File(
                      '$tmpDirPath/${Utils.generateRandomString(8)}.png',
                    );
                    await file.writeAsBytes(bytes);
                    if (!ownsEditor ||
                        submitting ||
                        imageList.length >= limit ||
                        !controls.active()) {
                      await file.tryDel();
                      return;
                    }
                    imageList.add(
                      FilePicModel(path: file.path, temporary: true),
                    );
                    enablePublish.value = true;
                  } catch (e) {
                    debugPrint('Screenshot failed: ${e.runtimeType}');
                  } finally {
                    _capturing = false;
                  }
                },
                icon: Icon(
                  Icons.enhance_photo_translate_outlined,
                  size: 28,
                  color: color,
                ),
                title: tr('pages.video.reply_new.view.title_4f73da0e'),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Future<void> onCustomPublish({List? pictures}) async {
    Map<String, int> atNameToMid = {};
    for (final e in editController.items) {
      if (e.type == RichTextType.at) {
        atNameToMid[e.rawText] ??= int.parse(e.id!);
      }
    }
    final message = editController.rawText;
    final res = await replyCommands.post(
      type: widget.replyType,
      oid: widget.oid,
      root: widget.root,
      parent: widget.parent,
      message: widget.replyItem != null && widget.replyItem!.root != 0
          ? tr('pages.video.reply_new.view.message_9e1dbb32', [
              widget.replyItem!.member.name,
              message,
            ])
          : message,
      atNameToMid: atNameToMid,
      pictures: pictures,
      syncToDynamic: _syncToDynamic.value,
    );
    if (!mounted || !confirmAuthor()) return;
    if (res case Success(:final response)) {
      hasPub = true;
      SmartDialog.showToast(
        tr('pages.video.reply_new.view.showtoast_34c680fe'),
      );
      finishRoute(context, response);
    } else {
      res.toast();
    }
  }

  Widget get latexBtn => SignalBuilder(
    builder: (_) {
      final latexOn = _latexOn.value;
      return ToolbarIconButton(
        onPressed: latexOn ? _unlatexify : _latexify,
        icon: const Icon(Icons.functions, size: 22),
        tooltip: tr('pages.video.reply_new.view.tooltip_f3fcceda'),
        selected: latexOn,
      );
    },
  );

  Future<void> _latexify() async {
    // value.text is the display space (\uFFFC per emote), the same space
    // _replaceBlocks applies deltas in; formula spans hold no items, so the
    // text there is byte-equivalent to rawText.
    final rawText = editController.value.text;
    if (rawText.trim().isEmpty) return;

    final (spans, warnings) = LatexToUnicode.convertSpans(rawText);
    if (spans.isEmpty) {
      SmartDialog.showToast(
        warnings.isEmpty
            ? tr('pages.video.reply_new.view.showtoast_0447cbc2')
            : tr('pages.video.reply_new.view.showtoast_e472c672', [
                warnings.join('、'),
              ]),
      );
      return;
    }

    _replaceBlocks(spans, rawText);
    _latexOn.value = true;
    if (warnings.isNotEmpty) {
      SmartDialog.showToast(
        tr('pages.video.reply_new.view.showtoast_6daea0eb', [
          warnings.join('、'),
        ]),
      );
    }
  }

  void _unlatexify() {
    // id 'latex' marks blocks created by _latexify.
    final blocks = editController.items
        .where((e) => e.type == .latex)
        .toList(growable: false);
    if (blocks.isEmpty) {
      _latexOn.value = false;
      return;
    }
    for (final item in blocks.reversed) {
      final oldValue = editController.value;
      final delta = RichTextEditingDeltaReplacement(
        oldText: oldValue.text,
        replacementText: item.rawText,
        replacedRange: TextRange(start: item.range.start, end: item.range.end),
        selection: TextSelection.collapsed(
          offset: item.range.start + item.rawText.length,
        ),
        composing: TextRange.empty,
        type: RichTextType.text,
      );
      final newValue = delta.apply(oldValue);
      if (oldValue == newValue) continue;
      editController
        ..syncRichText(delta)
        ..value = newValue;
    }
    _latexOn.value = false;
  }

  /// Replaces each formula span with a locked common-type block: the
  /// rendered Unicode goes into the block text, the LaTeX source into its
  /// rawText, and id 'latex' marks the block for toggling back.
  void _replaceBlocks(
    List<({int start, int end, String converted})> spans,
    String rawText,
  ) {
    for (final span in spans.reversed) {
      final oldValue = editController.value;
      final source = rawText.substring(span.start, span.end);
      final delta = RichTextEditingDeltaReplacement(
        oldText: oldValue.text,
        replacementText: span.converted,
        replacedRange: TextRange(start: span.start, end: span.end),
        selection: TextSelection.collapsed(
          offset: span.start + span.converted.length,
        ),
        composing: TextRange.empty,
        type: RichTextType.latex,
        rawText: source,
      );
      final newValue = delta.apply(oldValue);
      if (oldValue == newValue) continue;
      editController
        ..syncRichText(delta)
        ..value = newValue;
    }
  }

  @override
  MentionItem? get topMentionItem {
    final mentionItem = widget.mentionItem;
    if (mentionItem != null) return mentionItem;

    final replyItem = widget.replyItem;
    if (replyItem != null) {
      final basic = replyItem.memberV2.basic;
      return MentionItem(
        face: basic.face,
        name: basic.name,
        uid: replyItem.mid.toString(),
      );
    }

    return null;
  }
}
