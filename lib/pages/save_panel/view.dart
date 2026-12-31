import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/dynamics/domain/share.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/dynamic_panel.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class SavePanel extends StatefulWidget {
  const SavePanel({
    required this.item,
    this.share = const ReplyShare(),
    // reply
    this.upMid,
    super.key,
  });

  final dynamic upMid;
  final Object item;
  final ReplyShare share;

  @override
  State<SavePanel> createState() => _SavePanelState();

  static void toSavePanel(
    BuildContext context, {
    dynamic upMid,
    required Object item,
    ReplyShare share = const ReplyShare(),
  }) {
    final navigator = Navigator.of(context);
    if (!finishRoute(context)) return;
    navigator.push(
      PublishRoute(
        pageBuilder: (context, animation, secondaryAnimation) {
          return SavePanel(upMid: upMid, item: item, share: share);
        },
        motion: PublishMotion.fade,
      ),
    );
  }
}

class _SavePanelState extends State<SavePanel> {
  final boundaryKey = GlobalKey();

  bool showBottom = true;

  // item
  Object get _item => widget.item;
  late String viewType = tr('share.view');
  late String itemType = tr('share.item');

  //reply
  String? cover;
  _CoverType coverType = _CoverType.def16_9;
  String? title;
  int? pubdate;
  DateFormat dateFormat = DateFormatUtils.longFormatDs;
  String? uname;

  String uri = '';

  @override
  void initState() {
    super.initState();
    if (_item case final ReplyInfo i) {
      _parseReply(i);
    } else if (_item case final DynamicItemModel i) {
      final target = DynamicShare.from(i);
      uri = target.url;
      if (target.playable) viewType = tr('share.watch');
      itemType = target.badge ?? tr(target.label);
    } else if (_item case final Iterable<ReplyInfo> i) {
      _parseReply(i.first);
    }
  }

  void _parseReply(ReplyInfo reply) {
    itemType = tr('share.comment');
    final share = widget.share;
    cover = share.cover;
    title = share.title;
    uname = share.author;
    pubdate = share.publishedAt;
    if (share.square) {
      coverType = _CoverType.square;
      dateFormat = DateFormatUtils.longFormat;
    }
    uri = share.link(
      type: reply.type.toInt(),
      oid: reply.oid.toString(),
      id: reply.id.toString(),
      root: reply.hasRoot() ? reply.root.toString() : null,
    );
  }

  bool _saving = false;

  Future<void> _onSaveOrSharePic([bool isShare = false]) async {
    if (_saving) return;
    _saving = true;
    try {
      if (!isShare &&
          PlatformUtils.isMobile &&
          !await ImageUtils.checkPermissionDependOnSdkInt()) {
        return;
      }
      if (!mounted) return;
      final boundary = boundaryKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary || !boundary.attached) return;
      SmartDialog.showLoading();
      try {
        final image = await boundary.toImage(pixelRatio: 3);
        final data = await ImageUtils.uiImageToPngBytes(image, dispose: true);
        if (data == null || !mounted) return;
        final name =
            "${Constants.appName}_${itemType}_${DateFormatUtils.only0_9.format(DateTime.now())}";
        if (isShare) {
          final origin = await ShareUtils.sharePositionOrigin;
          if (!mounted || !finishRoute(context)) return;
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile.fromData(data, name: name, mimeType: 'image/png')],
              sharePositionOrigin: origin,
            ),
          );
        } else {
          final result = await ImageUtils.saveByteImg(
            bytes: data,
            fileName: name,
            showLoading: false,
          );
          if (mounted && result?.isSuccess == true) finishRoute(context);
        }
      } finally {
        SmartDialog.dismiss(status: SmartStatus.loading);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Share failed: ${e.runtimeType}');
    } finally {
      _saving = false;
    }
  }

  ReplyItemGrpc _handleReply(ReplyInfo i, [divider = true]) => ReplyItemGrpc(
    replyItem: i,
    replyLevel: 0,
    upMid: widget.upMid,
    needDivider: divider,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final padding = MediaQuery.viewPaddingOf(context);
    final maxWidth = MediaQuery.sizeOf(context).shortestSide;
    const coverSize = 65.0;
    late final coverHeight = MediaQuery.textScalerOf(context).scale(coverSize);

    final Widget child;

    switch (_item) {
      case ReplyInfo reply:
        child = _handleReply(reply, false);
      case DynamicItemModel dyn:
        child = DynamicPanel(item: dyn, isDetail: true, isSave: true);
      case Iterable<ReplyInfo> chain:
        final first = chain.first;
        final List<Widget> children;
        if (first.parent == .ZERO) {
          children = [
            _handleReply(first, false),
            Divider(
              height: 20,
              color: theme.dividerColor.withValues(alpha: 0.1),
              thickness: 3.5,
            ),
            ...chain.skip(1).map(_handleReply),
          ];
        } else {
          children = chain.map(_handleReply).toList();
        }
        child = Column(children: children);
      default:
        throw UnsupportedError(_item.toString());
    }

    return Stack(
      clipBehavior: .none,
      alignment: .center,
      children: [
        SingleChildScrollView(
          hitTestBehavior: .deferToChild,
          padding: .only(top: 12 + padding.top, bottom: 80 + padding.bottom),
          child: Container(
            width: maxWidth,
            padding: const .symmetric(horizontal: 12),
            child: RepaintBoundary(
              key: boundaryKey,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const .all(.circular(12)),
                ),
                // PopupRoute 没有 Material，显式继承主题字体供预览和截图使用。
                child: DefaultTextStyle(
                  style: TextTheme.of(context).bodyMedium!,
                  child: MotionSize(
                    curve: Curves.easeInOut,
                    alignment: .topCenter,
                    duration: const Duration(milliseconds: 255),
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .start,
                      children: [
                        IgnorePointer(child: child),
                        if (cover?.isNotEmpty == true &&
                            title?.isNotEmpty == true)
                          Container(
                            height: coverHeight + 16,
                            margin: const .symmetric(horizontal: 12),
                            padding: const .all(8),
                            decoration: BoxDecoration(
                              color: colorScheme.onInverseSurface,
                              borderRadius: const .all(.circular(8)),
                            ),
                            child: Row(
                              spacing: 10,
                              children: [
                                NetworkImgLayer(
                                  src: cover!,
                                  height: coverHeight,
                                  width: coverType == .def16_9
                                      ? coverSize * Style.aspectRatio16x9
                                      : coverSize,
                                  quality: 100,
                                  borderRadius: const .all(.circular(6)),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: .start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '$title\n',
                                          maxLines: 2,
                                          overflow: .ellipsis,
                                        ),
                                      ),
                                      if (pubdate != null)
                                        FittedBox(
                                          fit: .scaleDown,
                                          alignment: .centerLeft,
                                          child: Text(
                                            softWrap: false,
                                            DateFormatUtils.format(
                                              pubdate,
                                              format: dateFormat,
                                            ),
                                            style: TextStyle(
                                              color: colorScheme.outline,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        showBottom
                            ? Stack(
                                clipBehavior: .none,
                                children: [
                                  if (uri.isNotEmpty)
                                    Align(
                                      alignment: .centerRight,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              mainAxisSize: .min,
                                              crossAxisAlignment: .end,
                                              spacing: 4,
                                              children: [
                                                if (uname?.isNotEmpty == true)
                                                  Text(
                                                    '@$uname',
                                                    maxLines: 1,
                                                    overflow: .ellipsis,
                                                    style: TextStyle(
                                                      color:
                                                          colorScheme.primary,
                                                    ),
                                                  ),
                                                Text(
                                                  tr(
                                                    'pages.save_panel.view.text_f7c8ed9e',
                                                    [viewType, itemType],
                                                  ),
                                                  textAlign: .end,
                                                  style: TextStyle(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                                ),
                                                Text(
                                                  DateFormatUtils.longFormatDs
                                                      .format(.now()),
                                                  textAlign: .end,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: colorScheme.outline,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () => Utils.copyText(uri),
                                            child: Container(
                                              width: 88,
                                              height: 88,
                                              margin: const .all(12),
                                              padding: const .all(3),
                                              color: colorScheme.isDark
                                                  ? Colors.white
                                                  : colorScheme.surface,
                                              child: PrettyQrView.data(
                                                data: uri,
                                                decoration:
                                                    const PrettyQrDecoration(
                                                      shape:
                                                          PrettyQrSquaresSymbol(),
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  Align(
                                    alignment: .centerLeft,
                                    child: Image.asset(
                                      Assets.logo2,
                                      width: 100,
                                      cacheWidth: 100.cacheSize(context),
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: .topCenter,
                end: .bottomCenter,
                colors: [Colors.transparent, Colors.black54],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: padding.left,
                right: padding.right,
                bottom: 25 + padding.bottom,
              ),
              child: Row(
                spacing: 40,
                mainAxisAlignment: .center,
                children: [
                  iconButton(
                    size: 42,
                    tooltip: tr('pages.save_panel.view.tooltip_3fd47edc'),
                    icon: const Icon(Icons.clear),
                    onPressed: () => finishRoute(context),
                    bgColor: colorScheme.onInverseSurface,
                    iconColor: colorScheme.onSurfaceVariant,
                  ),
                  iconButton(
                    size: 42,
                    tooltip: showBottom
                        ? tr('pages.save_panel.view.tooltip_145219e7')
                        : tr('pages.save_panel.view.tooltip_4e1449e7'),
                    context: context,
                    icon: showBottom
                        ? const Icon(Icons.visibility_off)
                        : const Icon(Icons.visibility),
                    onPressed: () => setState(() {
                      showBottom = !showBottom;
                    }),
                  ),
                  if (PlatformUtils.isMobile)
                    iconButton(
                      size: 42,
                      tooltip: tr('pages.save_panel.view.tooltip_7e564575'),
                      context: context,
                      icon: const Icon(Icons.share),
                      onPressed: () => _onSaveOrSharePic(true),
                    ),
                  iconButton(
                    size: 42,
                    tooltip: tr('pages.save_panel.view.tooltip_a3030bf8'),
                    context: context,
                    icon: const Icon(Icons.save_alt),
                    onPressed: _onSaveOrSharePic,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _CoverType { def16_9, square }
