import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/motion/publish_route.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/png.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

/// A single export surface for posts, single replies and reply threads.
/// Callers provide a frozen choice of content and a destination. The poster
/// never queries a page controller or builds an interactive detail page.
class SharePoster extends StatefulWidget {
  const SharePoster({
    required this.child,
    required this.uri,
    required this.label,
    this.playable = false,
    this.cover,
    this.square = false,
    this.title,
    this.author,
    this.publishedAt,
    super.key,
  });
  final Widget child;
  final String uri;
  final String label;
  final bool playable;
  final String? cover;
  final bool square;
  final String? title;
  final String? author;
  final int? publishedAt;

  @override
  State<SharePoster> createState() => _SharePosterState();

  void show(BuildContext context) {
    if (!context.mounted || ModalRoute.isCurrentOf(context) != true) return;
    Navigator.of(context).push(
      PublishRoute<void>(
        pageBuilder: (context, animation, secondaryAnimation) => this,
        motion: PublishMotion.fade,
      ),
    );
  }
}

class _SharePosterState extends State<SharePoster> {
  final boundaryKey = GlobalKey();
  bool showBottom = true;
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
      SmartDialog.showLoading<void>();
      try {
        final image = await boundary.toImage(pixelRatio: 3);
        final data = await encodePng(image, dispose: true);
        if (!mounted) return;
        if (data == null) throw StateError('Poster unavailable');
        final name =
            "${Constants.appName}_${widget.label}_${DateFormatUtils.only0_9.format(DateTime.now())}";
        if (isShare) {
          final origin = await ShareUtils.sharePositionOrigin;
          if (!mounted || !dismissRoute(context)) return;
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
          if (mounted && result) dismissRoute(context);
        }
      } finally {
        SmartDialog.dismiss<void>(status: SmartStatus.loading);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Share failed: ${e.runtimeType}');
      if (mounted) SmartDialog.showToast(tr('people.saveFailed'));
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final padding = MediaQuery.viewPaddingOf(context);
    final maxWidth = MediaQuery.sizeOf(context).shortestSide;
    const coverSize = 65.0;
    late final coverHeight = MediaQuery.textScalerOf(context).scale(coverSize);

    final child = widget.child;
    final uri = widget.uri;
    final viewType = tr(widget.playable ? 'share.watch' : 'share.view');
    final itemType = widget.label;
    final cover = widget.cover;
    final title = widget.title;
    final pubdate = widget.publishedAt;
    final uname = widget.author;
    final dateFormat = widget.square
        ? DateFormatUtils.longFormat
        : DateFormatUtils.longFormatDs;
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
                                  width: !widget.square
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
                                          PressTarget(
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
                    onPressed: () => dismissRoute(context),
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
