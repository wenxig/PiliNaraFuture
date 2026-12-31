import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide TextField;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/animated_height.dart';
import 'package:pilinarafuture/common/widgets/draggable_sheet/dyn.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformClampingPhysics;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/data/commands.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';
import 'package:pilinarafuture/pages/common/publish/discard_guard.dart';
import 'package:pilinarafuture/pages/dynamics_mention/controller.dart';
import 'package:pilinarafuture/pages/emote/controller.dart';
import 'package:pilinarafuture/pages/emote/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/request_utils.dart';

class RepostPanel extends CommonRichTextPubPage {
  const RepostPanel({
    super.key,
    this.item,
    this.dynIdStr,
    this.onSuccess,
    // video
    this.rid,
    this.dynType,
    this.pic,
    this.title,
    this.uname,
    // reply
    this.replyInfo,
    // mention
    this.mentionItem,
    super.autofocus = false,
  });

  // video
  final int? rid;
  final int? dynType;
  final String? pic;
  final String? title;
  final String? uname;

  // reply
  final ({int oid, int replyType})? replyInfo;

  // mention
  final MentionItem? mentionItem;

  final DynamicItemModel? item;
  final String? dynIdStr;
  final VoidCallback? onSuccess;

  @override
  State<RepostPanel> createState() => _RepostPanelState();
}

class _RepostPanelState extends CommonRichTextPubPageState<RepostPanel>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;

  late final String? _pic;
  late final String _text;
  late final String? _uname;

  late final Signal<bool> _reply = signal(false);

  static const _durtion = Duration(milliseconds: 300);

  late final String _initialText;
  late final List<Object> _initialImages;
  final _sheet = DraggableScrollableController();
  @override
  void initState() {
    super.initState();
    _initialText = editController.rawText;
    _initialImages = List.of(imageList);
    late final modules = widget.item?.modules;
    late final moduleDynamic = modules?.moduleDynamic;
    late final major = moduleDynamic?.major;

    _pic =
        widget.pic ??
        major?.archive?.cover ??
        major?.pgc?.cover ??
        major?.opus?.pics?.firstOrNull?.url;

    _text =
        widget.title ??
        major?.opus?.summary?.text ??
        major?.archive?.title ??
        major?.pgc?.title ??
        moduleDynamic?.desc?.text ??
        '';

    _uname = widget.uname ?? modules?.moduleAuthor?.name;
  }

  @override
  void dispose() {
    _sheet.dispose();
    Get
      ..delete<EmotePanelController>()
      ..delete<DynMentionController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget page([ScrollController? scrollController]) => Column(
      crossAxisAlignment: .start,
      mainAxisSize: _expanded ? .max : .min,
      children: [
        if (!_expanded) const SizedBox(height: 10),
        _buildAppBar(),
        if (_expanded) ...[
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              controller: scrollController,
              physics: platformClampingPhysics,
              children: _buildEditPanel(),
            ),
          ),
          _buildToolbar,
          buildPanelContainer(Colors.transparent),
        ] else ...[
          ..._buildEditPanel(),
          ..._buildDismiss(),
        ],
      ],
    );

    return _guard(
      AnimatedHeight(
        vsync: this,
        expand: _expanded,
        curve: Curves.ease,
        duration: _durtion,
        child: _expanded
            ? DynDraggableScrollableSheet(
                snap: true,
                expand: false,
                minChildSize: 0.15,
                shouldCloseOnMinExtent: false,
                controller: _sheet,
                maxChildSize: 1,
                initialChildSize: 1,
                snapSizes: const [1],
                builder: (context, scrollController) => page(scrollController),
              )
            : page(),
      ),
    );
  }

  List<Widget> _buildEditPanel() => [
    Padding(
      padding: const .symmetric(horizontal: 16),
      child: _expanded
          ? _buildEditWidget()
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(width: 2, color: theme.colorScheme.primary),
                ),
              ),
              child: _buildEditPlaceHolder(),
            ),
    ),
    const SizedBox(height: 10),
    _buildRefWidget(),
  ];

  Widget _buildRefWidget() => Card(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          if (_pic != null) ...[
            NetworkImgLayer(
              width: 40,
              height: 40,
              src: _pic,
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_uname?.isNotEmpty == true)
                  Text(
                    '@$_uname',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 13,
                    ),
                  ),
                Text(_text, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildEditPlaceHolder() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      setState(() => _expanded = true);
      Timer(_durtion, () {
        if (mounted) {
          focusNode.requestFocus();
        }
      });
    },
    child: SizedBox(
      width: double.infinity,
      child: Text(
        tr('pages.dynamics_repost.view.text_21fbaf3a'),
        style: TextStyle(
          height: 1.75,
          fontSize: 15,
          color: theme.colorScheme.outline,
        ),
      ),
    ),
  );

  Widget _buildEditWidget() => RichTextField(
    key: key,
    controller: editController,
    minLines: 4,
    maxLines: null,
    autofocus: false,
    focusNode: focusNode,
    onSubmitted: onSubmitted,
    decoration: InputDecoration(
      hintText: tr('pages.dynamics_repost.view.hinttext_21fbaf3a'),
      hintStyle: TextStyle(color: theme.colorScheme.outline),
      border: const OutlineInputBorder(
        borderSide: BorderSide.none,
        gapPadding: 0,
      ),
      contentPadding: EdgeInsets.zero,
    ),
    // inputFormatters: [LengthLimitingTextInputFormatter(1000)],
  );

  Widget _buildAppBar() => !_expanded
      ? Row(
          children: [
            const SizedBox(width: 16),
            Text(
              widget.rid != null
                  ? tr('pages.dynamics_repost.view.text_d8216c17')
                  : tr('pages.dynamics_repost.view.text_a824a165'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            TextButton(
              onPressed: onPublishThrottle,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                widget.rid != null
                    ? tr('pages.dynamics_repost.view.text_9b371d4d')
                    : tr('pages.dynamics_repost.view.text_1d3e0875'),
              ),
            ),
            const SizedBox(width: 16),
          ],
        )
      : Container(
          height: 66,
          padding: const EdgeInsets.all(16),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: IconButton(
                    tooltip: tr('pages.dynamics_repost.view.tooltip_572cf45b'),
                    style: ButtonStyle(
                      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                      backgroundColor: WidgetStatePropertyAll(
                        theme.colorScheme.secondaryContainer,
                      ),
                    ),
                    onPressed: () => Navigator.maybePop(context),
                    icon: Icon(
                      Icons.arrow_back_outlined,
                      size: 18,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
              Center(
                child: Text(
                  widget.rid != null
                      ? tr('pages.dynamics_repost.view.text_d8216c17')
                      : tr('pages.dynamics_repost.view.text_a824a165'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: onPublishThrottle,
                  style: FilledButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    widget.rid != null
                        ? tr('pages.dynamics_repost.view.text_b61f333b')
                        : tr('pages.dynamics_repost.view.text_02107ba3'),
                  ),
                ),
              ),
            ],
          ),
        );

  Widget get _buildToolbar => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        emojiBtn,
        const SizedBox(width: 16),
        atBtn,
        const Spacer(),
        if (widget.replyInfo != null) replyBtn,
      ],
    ),
  );

  Widget get replyBtn {
    return SignalBuilder(
      builder: (_) {
        final reply = _reply.value;
        final color = reply
            ? theme.colorScheme.primary
            : theme.colorScheme.outline;
        return GestureDetector(
          onTap: _reply.invert,
          behavior: .translucent,
          child: SizedBox(
            height: 36,
            child: Row(
              spacing: 4,
              mainAxisSize: .min,
              children: [
                reply
                    ? Icon(Icons.check_box_outlined, color: color, size: 20)
                    : Icon(
                        Icons.check_box_outline_blank_outlined,
                        color: color,
                        size: 20,
                      ),
                Text(
                  tr('pages.dynamics_repost.view.text_7531c981'),
                  style: TextStyle(color: color, height: 1),
                  strutStyle: const StrutStyle(leading: 0, height: 1),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildDismiss() => [
    const SizedBox(height: 10),
    Divider(height: 1, color: theme.colorScheme.outline.withValues(alpha: 0.1)),
    ListTile(
      dense: true,
      onTap: () => Navigator.maybePop(context),
      title: Center(
        child: Text(
          tr('pages.dynamics_repost.view.text_2cd0f3be'),
          style: TextStyle(color: theme.colorScheme.outline),
        ),
      ),
    ),
    SizedBox(height: 10 + MediaQuery.viewPaddingOf(context).bottom),
  ];

  @override
  Widget? get customPanel => EmotePanel(onChoose: onChooseEmote);

  List<Map<String, dynamic>>? getRepostContent(DynamicItemModel item) {
    try {
      return [
        {"raw_text": "//", "type": 1, "biz_id": ""},
        {
          "raw_text": "@${item.modules.moduleAuthor!.name}",
          "type": 2,
          "biz_id": item.modules.moduleAuthor!.mid.toString(),
        },
        {"raw_text": ":", "type": 1, "biz_id": ""},
        ...item.modules.moduleDynamic!.desc!.richTextNodes!.map((e) {
          int type;
          String bizId;
          switch (e.type) {
            case 'RICH_TEXT_NODE_TYPE_EMOJI':
              type = 9;
              bizId = '';
            case 'RICH_TEXT_NODE_TYPE_AT':
              type = 2;
              bizId = e.rid ?? '';
            case 'RICH_TEXT_NODE_TYPE_TEXT':
            default:
              type = 1;
              bizId = '';
          }
          return {"raw_text": e.origText, "type": type, "biz_id": bizId};
        }),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<void> _replyIfNeeded() async {
    final replyInfo = widget.replyInfo;
    if (replyInfo == null || !_reply.value || editController.items.isEmpty) {
      return;
    }
    final Map<String, int> atNameToMid = {};
    for (final e in editController.items) {
      if (e.type == .at) {
        atNameToMid[e.rawText] ??= int.parse(e.id!);
      }
    }
    final message = editController.rawText;
    final res = await replyCommands.post(
      type: replyInfo.replyType,
      oid: replyInfo.oid,
      message: message,
      atNameToMid: atNameToMid,
    );
    if (res is! Success) {
      SmartDialog.showToast(
        tr('pages.dynamics_repost.view.showtoast_abb749d1', [res]),
      );
    }
  }

  @override
  Future<void> onCustomPublish({List? pictures}) async {
    SmartDialog.showLoading();
    _replyIfNeeded();
    List<Map<String, dynamic>>? richContent = getRichContent();
    final hasRichText = richContent != null;
    List<Map<String, dynamic>>? repostContent = widget.item?.orig != null
        ? getRepostContent(widget.item!)
        : null;
    if (hasRichText && repostContent != null) {
      richContent.addAll(repostContent);
    }
    final res = await DynamicsHttp.createDynamic(
      mid: activeAccounts.main.mid,
      dynIdStr: widget.item?.idStr ?? widget.dynIdStr,
      rid: widget.rid,
      dynType: widget.dynType,
      rawText: hasRichText ? null : editController.text,
      extraContent: richContent ?? repostContent,
    );
    SmartDialog.dismiss();
    if (res case Success(:final response)) {
      hasPub = true;
      Get.back();
      SmartDialog.showToast(
        tr('pages.dynamics_repost.view.showtoast_4c008b56'),
      );
      widget.onSuccess?.call();
      final id = response?['dyn_id'];
      RequestUtils.insertCreatedDyn(id);
      RequestUtils.checkCreatedDyn(id: id, dynText: editController.rawText);
    } else {
      res.toast();
    }
  }

  Widget _guard(Widget child) => DiscardGuard(
    changed: () =>
        editController.rawText != _initialText ||
        !listEquals(_initialImages, imageList) ||
        _reply.value,
    sheet: _sheet,
    child: child,
  );
  @override
  void onSave() {}

  @override
  MentionItem? get topMentionItem => widget.mentionItem;
}
