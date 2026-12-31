import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

const _iconSize = 20.0;

void showPgcCover(
  BuildContext context, {
  required String? title,
  required String? cover,
  dynamic aid,
  String? bvid,
}) => imageSaveDialog(
  context,
  title: title,
  cover: cover,
  aid: aid,
  bvid: bvid,
  orientation: .portrait,
  aspectRatio: Style.aspectRatio3x4,
);

void imageSaveDialog(
  BuildContext context, {
  required String? title,
  required String? cover,
  dynamic aid,
  String? bvid,
  Orientation orientation = .landscape,
  double aspectRatio = Style.aspectRatio16x9,
}) {
  Navigator.of(context).push(
    PublishRoute(
      motion: PublishMotion.scale,
      pageBuilder: (context, animation, secondaryAnimation) {
        final colorScheme = ColorScheme.of(context);
        final double width, height;
        switch (orientation) {
          case .portrait:
            height = MediaQuery.sizeOf(context).shortestSide * 0.8;
            width = height * aspectRatio;
          case .landscape:
            width = MediaQuery.sizeOf(context).shortestSide - 16;
            height = width / aspectRatio;
        }

        return Center(
          child: SingleChildScrollView(
            child: Container(
              width: width,
              margin: const .symmetric(horizontal: Style.safeSpace),
              decoration: _ImageDecoration(
                imageHeight: height,
                color: colorScheme.surface,
                borderRadius: const .all(Style.imgRadius),
              ),
              child: Column(
                mainAxisSize: .min,
                children: [
                  IgnorePointer(
                    child: NetworkImgLayer(
                      src: cover,
                      quality: 100,
                      width: width,
                      height: height,
                      borderRadius: const .vertical(top: Style.imgRadius),
                    ),
                  ),
                  Padding(
                    padding: const .fromLTRB(12, 10, 8, 10),
                    child: Row(
                      children: [
                        if (title != null)
                          Expanded(
                            child: SelectionText(
                              title,
                              style: TextStyle(
                                fontSize: 14,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        if (aid != null || bvid != null)
                          iconButton(
                            iconSize: _iconSize,
                            tooltip: tr(
                              'common.widgets.image.image_save.tooltip_5d2cb017',
                            ),
                            onPressed: () {
                              if (finishRoute(context)) {
                                addToWatchLater(aid: aid, bvid: bvid);
                              }
                            },
                            icon: const Icon(Icons.watch_later_outlined),
                          ),
                        if (cover != null && cover.isNotEmpty) ...[
                          if (PlatformUtils.isMobile)
                            iconButton(
                              iconSize: _iconSize,
                              tooltip: tr(
                                'common.widgets.image.image_save.tooltip_7e564575',
                              ),
                              onPressed: () {
                                if (!finishRoute(context)) return;
                                ImageUtils.onShareImg(cover);
                              },
                              icon: const Icon(Icons.share),
                            )
                          else
                            iconButton(
                              iconSize: 18,
                              tooltip: tr(
                                'common.widgets.image.image_save.tooltip_8e86f9b1',
                              ),
                              onPressed: () {
                                if (!finishRoute(context)) return;
                                Utils.copyText(cover);
                              },
                              icon: const Icon(Icons.copy),
                            ),
                          iconButton(
                            iconSize: _iconSize,
                            tooltip: tr(
                              'common.widgets.image.image_save.tooltip_527deafe',
                            ),
                            onPressed: () async {
                              bool saveStatus = await ImageUtils.downloadImg([
                                cover,
                              ]);
                              if (saveStatus && context.mounted) {
                                finishRoute(context);
                              }
                            },
                            icon: const Icon(Icons.download),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _ImageDecoration extends Decoration {
  const _ImageDecoration({
    required this.color,
    required this.imageHeight,
    required this.borderRadius,
  });

  final Color color;
  final double imageHeight;
  final BorderRadius borderRadius;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) {
    return Path()..addRRect(borderRadius.resolve(textDirection).toRRect(rect));
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other.runtimeType != runtimeType) {
      return false;
    }
    return other is _ImageDecoration &&
        other.color == color &&
        other.borderRadius == borderRadius &&
        imageHeight == other.imageHeight;
  }

  @override
  int get hashCode => Object.hash(color, borderRadius, imageHeight);

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) {
    return position.dy >= imageHeight;
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    assert(onChanged != null);
    return _ImageDecorationPainter(this, onChanged);
  }
}

class _ImageDecorationPainter extends BoxPainter {
  _ImageDecorationPainter(this._decoration, super.onChanged);

  final _ImageDecoration _decoration;

  Paint? _cachedBackgroundPaint;
  Paint _getBackgroundPaint(Rect rect) {
    if (_cachedBackgroundPaint == null) {
      final paint = Paint()..color = _decoration.color;
      _cachedBackgroundPaint = paint;
    }

    return _cachedBackgroundPaint!;
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    assert(configuration.size != null);
    final Rect rect = offset & configuration.size!;
    canvas.drawRRect(
      _decoration.borderRadius.toRRect(rect),
      _getBackgroundPaint(rect),
    );
  }

  @override
  String toString() {
    return '_ImagePainter for $_decoration';
  }
}
