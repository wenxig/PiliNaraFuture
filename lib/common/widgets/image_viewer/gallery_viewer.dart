import 'package:pilinarafuture/settings/settings.dart';
/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/gestures.dart' show LongPressGestureRecognizer;
import 'package:flutter/physics.dart' show SpringSimulation, Tolerance;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart' hide Image;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/gesture/image_double_tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/gesture/image_horizontal_drag_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/gesture/image_tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/hero_dialog_route.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/image.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/loading_indicator.dart'
    as gallery;
import 'package:pilinarafuture/common/widgets/image_viewer/viewer.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/menu/transition.dart';
import 'package:pilinarafuture/design/menu_position.dart';
import 'package:pilinarafuture/design/motion/color.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/viewport.dart';
import 'package:pilinarafuture/domain/numbers.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/screen.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/max_screen_size.dart';
import 'package:pilinarafuture/utils/utils.dart';

///
/// created by dom on 2026/02/14
///

Offset galleryDragOffset(Offset direction, double progress, double height) =>
    direction * (progress * height);

SpringSimulation galleryRebound(double progress, double velocity) =>
    SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: 900),
      progress,
      0,
      velocity,
      snapToEnd: true,
      tolerance: const Tolerance(distance: .0005, velocity: .02),
    );

bool shouldDismissGallery(
  double progress,
  double velocityY,
  double directionY,
) => progress > 0 && (progress > .2 || velocityY * directionY > 110);

Future<void> showGallery({
  int initialPage = 0,
  required List<SourceModel> imgList,
  int? quality,
  ValueChanged<int>? onPageChanged,
  String tag = '',
  List<Object>? imageTags,
}) {
  return nav.navigatorKey.currentState!.push<void>(
    HeroDialogRoute(
      pageBuilder: (context, animation, secondaryAnimation) => GalleryViewer(
        sources: imgList,
        initIndex: initialPage,
        quality: quality ?? prefs.read(K.defaultPicQa),
        onPageChanged: onPageChanged,
        tag: tag,
        imageTags: imageTags,
      ),
    ),
  );
}

class GalleryViewer extends StatefulWidget {
  const GalleryViewer({
    super.key,
    this.minScale = 1.0,
    this.maxScale = 8.0,
    required this.quality,
    required this.sources,
    this.initIndex = 0,
    this.onPageChanged,
    this.tag = '',
    this.imageTags,
  }) : assert(imageTags == null || imageTags.length == sources.length);

  final double minScale;
  final double maxScale;
  final int quality;
  final List<SourceModel> sources;
  final int initIndex;
  final ValueChanged<int>? onPageChanged;
  final String tag;

  /// Optional per-image identities for duplicate URLs in the same post.
  final List<Object>? imageTags;

  @override
  State<GalleryViewer> createState() => _GalleryViewerState();
}

class _GalleryViewerState extends State<GalleryViewer>
    with SingleTickerProviderStateMixin {
  late Size _containerSize;
  late final int _quality;
  late final Signal<int> _currIndex;
  GlobalKey? _key;
  EdgeInsets? _padding;

  late bool _hasInit = false;
  Player? _player;
  VideoController? _videoController;

  late final PageController _pageController;

  late final ImageTapGestureRecognizer _tapGestureRecognizer;
  late final ImageDoubleTapGestureRecognizer _doubleTapGestureRecognizer;
  late final ImageHorizontalDragGestureRecognizer
  _horizontalDragGestureRecognizer;
  ImageHorizontalDragGestureRecognizer horizontalDragGestureRecognizer() {
    return _horizontalDragGestureRecognizer;
  }

  late final LongPressGestureRecognizer _longPressGestureRecognizer;

  late final AnimationController _animateController;
  late final Animation<Color?> _opacityAnimation;
  double dx = 0, dy = 0;

  Offset _offset = Offset.zero;
  bool _dragging = false;

  String _getActualUrl(String url) {
    return _quality != 100 ? thumbnailUrl(url, _quality) : url.http2https;
  }

  Future<void> _initPlayer() async {
    assert(_player == null);
    final player = await Player.create();
    _videoController = await VideoController.create(player);
    if (!mounted) {
      player.dispose();
      _videoController = null;
      return;
    }
    _player = player;
    final currItem = widget.sources[_currIndex.value];
    if (currItem.sourceType == .livePhoto) {
      player.open(
        Media(
          currItem.liveUrl!,
          extras: NetworkProxy.mediaOptions(currItem.liveUrl!),
        ),
      );
      _currIndex.notifyMutation();
    }
  }

  @override
  void initState() {
    super.initState();
    _quality = prefs.read(K.previewQuality);
    _currIndex = signal(widget.initIndex);
    final item = widget.sources[widget.initIndex];
    _playIfNeeded(item);

    if (!item.isLongPic) {
      _key = GlobalKey();
      WidgetsBinding.instance.addPostFrameCallback((_) => _key = null);
    }

    _pageController = PageController(initialPage: widget.initIndex);

    _tapGestureRecognizer = ImageTapGestureRecognizer()..onTap = _onTap;
    if (PlatformUtils.isDesktop) {
      _tapGestureRecognizer.onSecondaryTapUp = _showDesktopMenu;
    }
    _doubleTapGestureRecognizer = ImageDoubleTapGestureRecognizer()
      ..onDoubleTap = () {};
    _horizontalDragGestureRecognizer = ImageHorizontalDragGestureRecognizer();
    _longPressGestureRecognizer = LongPressGestureRecognizer()
      ..onLongPress = _onLongPress;
    _animateController = AnimationController(vsync: this);

    _opacityAnimation = _animateController.drive(
      ColorTween(begin: Colors.black, end: Colors.transparent),
    );
  }

  late final bool _hideSystemBar;

  void _initHideSystemBar() {
    if (PlatformUtils.isAndroid) {
      if (systemBarsVisible) {
        final size = DeviceUtils.size;
        _hideSystemBar = !MaxScreenSize.isWindowMode(
          width: size.width,
          height: size.height,
        );
      } else {
        _hideSystemBar = false;
      }
    } else if (PlatformUtils.isIOS) {
      _hideSystemBar = systemBarsVisible;
    } else {
      _hideSystemBar = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = MediaQuery.maybeGestureSettingsOf(context);
    _tapGestureRecognizer.gestureSettings = settings;
    _doubleTapGestureRecognizer.gestureSettings = settings;
    _horizontalDragGestureRecognizer.gestureSettings = settings;
    _longPressGestureRecognizer.gestureSettings = settings;
    if (MediaQuery.disableAnimationsOf(context) &&
        _animateController.isAnimating) {
      _animateController.reset();
    }
    if (_padding == null) {
      final padding = MediaQuery.viewPaddingOf(context);
      _padding = padding;
      _initHideSystemBar();
      if (_hideSystemBar) {
        unawaited(AppViewport.holdInsets(context, padding, hideSystemBar));
      }
    }
  }

  Matrix4 _onTransform(double val) {
    final scale = val.lerp(1.0, 0.25);

    final offset = galleryDragOffset(
      Offset(dx, dy),
      val,
      _containerSize.height,
    );
    final tmp = (1.0 - scale) / 2.0;
    return Matrix4.diagonal3Values(scale, scale, scale)..setTranslationRaw(
      offset.dx + _containerSize.width * tmp,
      offset.dy + _containerSize.height * tmp,
      0,
    );
  }

  void _updateMoveAnimation() {
    dy = _offset.dy.sign;
    if (dy == 0) {
      dx = 0;
    } else {
      dx = _offset.dx / _offset.dy.abs();
    }
  }

  void _onDragStart(ScaleStartDetails details) {
    _dragging = true;

    if (_animateController.isAnimating) {
      final progress = _animateController.value;
      _animateController.stop();
      _offset = galleryDragOffset(
        Offset(dx, dy),
        progress,
        _containerSize.height,
      );
    } else {
      _offset = Offset.zero;
      _animateController.value = 0.0;
    }
    _updateMoveAnimation();
  }

  void _onDragUpdate(ScaleUpdateDetails details) {
    if (!_dragging || _animateController.isAnimating) {
      return;
    }

    _offset += details.focalPointDelta;
    _updateMoveAnimation();

    if (!_animateController.isAnimating) {
      _animateController.value = _offset.dy.abs() / _containerSize.height;
    }
  }

  void _onDragEnd(ScaleEndDetails details) {
    if (!_dragging || _animateController.isAnimating) {
      return;
    }

    _dragging = false;

    if (!_animateController.isDismissed) {
      if (shouldDismissGallery(
        _animateController.value,
        details.velocity.pixelsPerSecond.dy,
        dy,
      )) {
        dismissRoute(context);
      } else if (MediaQuery.disableAnimationsOf(context)) {
        _animateController.reset();
      } else {
        _animateController.animateWith(
          galleryRebound(
            _animateController.value,
            details.velocity.pixelsPerSecond.dy * dy / _containerSize.height,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    _player = null;
    _videoController = null;
    _pageController.dispose();
    _animateController.dispose();
    _tapGestureRecognizer.dispose();
    _doubleTapGestureRecognizer
      ..onDoubleTapDown = null
      ..onDoubleTap = null
      ..dispose();
    _longPressGestureRecognizer.dispose();
    if (widget.quality != _quality) {
      for (final item in widget.sources) {
        if (item.sourceType == SourceType.networkImage) {
          CachedNetworkImageProvider(_getActualUrl(item.url)).evict();
        }
      }
    }
    _currIndex.dispose();
    super.dispose();
    if (_hideSystemBar) {
      showSystemBar();
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    _tapGestureRecognizer.addPointer(event);
    _doubleTapGestureRecognizer.addPointer(event);
    _longPressGestureRecognizer.addPointer(event);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: .opaque,
      onPointerDown: _onPointerDown,
      child: Stack(
        fit: .expand,
        alignment: .center,
        clipBehavior: .none,
        children: [
          ColoredBoxTransition(color: _opacityAnimation),
          LayoutBuilder(
            builder: (context, constraints) {
              _containerSize = constraints.biggest;
              return MatrixTransition(
                alignment: .topLeft,
                animation: _animateController,
                onTransform: _onTransform,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: tabBarScrollPhysics,
                  ),
                  itemCount: widget.sources.length,
                  itemBuilder: _itemBuilder,
                  horizontalDragGestureRecognizer:
                      horizontalDragGestureRecognizer,
                ),
              );
            },
          ),
          _buildIndicator,
        ],
      ),
    );
  }

  Widget get _buildIndicator => Positioned(
    bottom: 0,
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: Container(
        padding: _padding! + const EdgeInsets.fromLTRB(12, 8, 20, 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.3)],
          ),
        ),
        alignment: Alignment.center,
        child: SignalBuilder(
          builder: (_) => Text(
            "${_currIndex.value + 1}/${widget.sources.length}",
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    ),
  );

  void _playIfNeeded(SourceModel item) {
    if (item.sourceType == .livePhoto) {
      if (_player != null) {
        _player!.open(
          Media(
            item.liveUrl!,
            extras: NetworkProxy.mediaOptions(item.liveUrl!),
          ),
        );
      } else if (!_hasInit) {
        _hasInit = true;
        _initPlayer();
      }
    }
  }

  void _onPageChanged(int index) {
    _player?.pause();
    _playIfNeeded(widget.sources[index]);
    _currIndex.value = index;
    widget.onPageChanged?.call(index);
  }

  late final ValueChanged<int>? _onChangePage = widget.sources.length == 1
      ? null
      : (int offset) {
          final currPage = _pageController.page?.round() ?? 0;
          final nextPage = (currPage + offset).clamp(
            0,
            widget.sources.length - 1,
          );
          if (nextPage != currPage) {
            if (MediaQuery.disableAnimationsOf(context)) {
              _pageController.jumpToPage(nextPage);
              return;
            }
            _pageController.animateToPage(
              nextPage,
              duration: const Duration(milliseconds: 200),
              curve: Curves.ease,
            );
          }
        };

  Widget _itemBuilder(BuildContext context, int index) {
    final item = widget.sources[index];
    final Widget child;
    switch (item.sourceType) {
      case SourceType.fileImage:
        child = Image.file(
          key: _key,
          File(item.url),
          filterQuality: .low,
          minScale: widget.minScale,
          maxScale: widget.maxScale,
          containerSize: _containerSize,
          onDragStart: _onDragStart,
          onDragUpdate: _onDragUpdate,
          onDragEnd: _onDragEnd,
          doubleTapGestureRecognizer: _doubleTapGestureRecognizer,
          horizontalDragGestureRecognizer: _horizontalDragGestureRecognizer,
          onChangePage: _onChangePage,
        );
      case SourceType.networkImage:
        final isLongPic = item.isLongPic;
        child = Image(
          key: _key,
          image: CachedNetworkImageProvider(_getActualUrl(item.url)),
          minScale: widget.minScale,
          maxScale: widget.maxScale,
          containerSize: _containerSize,
          doubleTapGestureRecognizer: _doubleTapGestureRecognizer,
          horizontalDragGestureRecognizer: _horizontalDragGestureRecognizer,
          onChangePage: _onChangePage,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) {
              return child;
            }
            if (frame == null) {
              if (widget.quality == _quality) {
                return child;
              } else {
                return Image(
                  image: ResizeImage.resizeIfNeeded(
                    _containerSize.width.cacheSize(context),
                    null,
                    CachedNetworkImageProvider(
                      thumbnailUrl(item.url, widget.quality),
                    ),
                  ),
                  minScale: widget.minScale,
                  maxScale: widget.maxScale,
                  containerSize: _containerSize,
                  onDragStart: null,
                  onDragUpdate: null,
                  onDragEnd: null,
                  doubleTapGestureRecognizer: _doubleTapGestureRecognizer,
                  horizontalDragGestureRecognizer:
                      _horizontalDragGestureRecognizer,
                  onChangePage: _onChangePage,
                );
                // final isLongPic = item.isLongPic;
                // return CachedNetworkImage(
                //   fadeInDuration: Duration.zero,
                //   fadeOutDuration: Duration.zero,
                //   // fit: isLongPic ? .fitWidth : null,
                //   // alignment: isLongPic ? .topCenter : .center,
                //   imageUrl: thumbnailUrl(item.url, widget.quality),
                //   placeholder: (_, _) => const SizedBox.expand(),
                // );
              }
            }
            return child;
          },
          loadingBuilder: loadingBuilder,
          onDragStart: _onDragStart,
          onDragUpdate: _onDragUpdate,
          onDragEnd: _onDragEnd,
        );
        if (isLongPic) {
          return child;
        }
      case SourceType.livePhoto:
        child = SignalBuilder(
          key: _key,
          builder: (_) => _currIndex.value == index && _videoController != null
              ? Viewer(
                  minScale: widget.minScale,
                  maxScale: widget.maxScale,
                  containerSize: _containerSize,
                  childSize: _containerSize,
                  onDragStart: _onDragStart,
                  onDragUpdate: _onDragUpdate,
                  onDragEnd: _onDragEnd,
                  doubleTapGestureRecognizer: _doubleTapGestureRecognizer,
                  horizontalDragGestureRecognizer:
                      _horizontalDragGestureRecognizer,
                  onChangePage: _onChangePage,
                  child: FittedBox(
                    child: SimpleVideo(
                      controller: _videoController!,
                      fill: Colors.transparent,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        );
    }
    return Hero(
      tag: widget.imageTags?[index] ?? '${item.url}${widget.tag}',
      child: child,
    );
  }

  static const Duration _kTapDiff = Duration(milliseconds: 300);

  void _onTap() {
    if (_tapGestureRecognizer.timeStamp -
            _doubleTapGestureRecognizer.timeStamp <
        _kTapDiff) {
      return;
    }
    dismissRoute(context);
  }

  void _onLongPress() {
    final item = widget.sources[_currIndex.value];
    if (item.sourceType == .fileImage) return;
    HapticFeedback.mediumImpact();
    showAppDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (PlatformUtils.isMobile)
            DialogOption(
              onPressed: () {
                dismissRoute(context);
                ImageUtils.onShareImg(item.url);
              },
              child: Text(
                tr('common.widgets.image_viewer.gallery_viewer.text_7e564575'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
          DialogOption(
            onPressed: () {
              dismissRoute(context);
              Utils.copyText(item.url);
            },
            child: Text(
              tr('common.widgets.image_viewer.gallery_viewer.text_8e86f9b1'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
          DialogOption(
            onPressed: () {
              dismissRoute(context);
              ImageUtils.downloadImg([item.url]);
            },
            child: Text(
              tr('common.widgets.image_viewer.gallery_viewer.text_850de13a'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
          if (PlatformUtils.isDesktop) ...[
            DialogOption(
              onPressed: () {
                dismissRoute(context);
                ImageUtils.copyImg(item.url);
              },
              child: Text(
                tr('common.widgets.image_viewer.gallery_viewer.text_4c2b82e6'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            DialogOption(
              onPressed: () {
                dismissRoute(context);
                LinkOpener.open(item.url);
              },
              child: Text(
                tr('common.widgets.image_viewer.gallery_viewer.text_46302248'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
          if (widget.sources.length > 1)
            DialogOption(
              onPressed: () {
                dismissRoute(context);
                ImageUtils.downloadImg(
                  widget.sources.map((item) => item.url).toList(),
                );
              },
              child: Text(
                tr('common.widgets.image_viewer.gallery_viewer.text_3439118a'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
          if (item.sourceType == SourceType.livePhoto)
            DialogOption(
              onPressed: () {
                dismissRoute(context);
                ImageUtils.downloadLivePhoto(
                  url: item.url,
                  liveUrl: item.liveUrl!,
                  width: item.width!,
                  height: item.height!,
                );
              },
              child: Text(
                tr('common.widgets.image_viewer.gallery_viewer.text_d747ef4c', [
                  PlatformUtils.isIOS
                      ? ' Live Photo'
                      : tr(
                          'common.widgets.image_viewer.gallery_viewer.argument_c20f7618',
                        ),
                ]),
                style: const TextStyle(fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }

  void _showDesktopMenu(TapUpDetails details) {
    final item = widget.sources[_currIndex.value];
    if (item.sourceType == .fileImage) return;
    showMorphMenu(
      context: context,
      position: menuPosition(details.globalPosition),
      clipBehavior: Clip.antiAlias,
      items: [
        CustomPopupMenuItem<void>(
          height: 42,
          onTap: () => ImageUtils.downloadImg([item.url]),
          child: Text(
            tr('common.widgets.image_viewer.gallery_viewer.text_850de13a'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        CustomPopupMenuItem<void>(
          height: 42,
          onTap: () => ImageUtils.copyImg(item.url),
          child: Text(
            tr('common.widgets.image_viewer.gallery_viewer.text_4c2b82e6'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        CustomPopupMenuItem<void>(
          height: 42,
          onTap: () => Utils.copyText(item.url),
          child: Text(
            tr('common.widgets.image_viewer.gallery_viewer.text_8e86f9b1'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        CustomPopupMenuItem<void>(
          height: 42,
          onTap: () => LinkOpener.open(item.url),
          child: Text(
            tr('common.widgets.image_viewer.gallery_viewer.text_46302248'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        if (widget.sources.length > 1)
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => ImageUtils.downloadImg(
              widget.sources.map((item) => item.url).toList(),
            ),
            child: Text(
              tr('common.widgets.image_viewer.gallery_viewer.text_3439118a'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        if (item.sourceType == SourceType.livePhoto)
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => ImageUtils.downloadLivePhoto(
              url: item.url,
              liveUrl: item.liveUrl!,
              width: item.width!,
              height: item.height!,
            ),
            child: Text(
              tr('common.widgets.image_viewer.gallery_viewer.text_288d8a34'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
      ],
    );
  }

  Widget loadingBuilder(
    BuildContext context,
    Widget child,
    ImageChunkEvent? loadingProgress,
  ) {
    return Stack(
      fit: .expand,
      alignment: .center,
      clipBehavior: .none,
      children: [
        child,
        if (loadingProgress != null &&
            loadingProgress.expectedTotalBytes != null &&
            loadingProgress.cumulativeBytesLoaded !=
                loadingProgress.expectedTotalBytes)
          Center(
            child: gallery.LoadingIndicator(
              size: 39.4,
              progress:
                  loadingProgress.cumulativeBytesLoaded /
                  loadingProgress.expectedTotalBytes!,
            ),
          ),
      ],
    );
  }
}
