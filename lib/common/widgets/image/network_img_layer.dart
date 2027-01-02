import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/models/common/image_type.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/settings/visuals.dart';

class NetworkImgLayer extends StatelessWidget {
  const NetworkImgLayer({
    super.key,
    required this.src,
    required this.width,
    required this.height,
    this.type = .def,
    this.fadeOutDuration = const Duration(milliseconds: 120),
    this.fadeInDuration = const Duration(milliseconds: 120),
    this.quality = 1,
    this.borderRadius = Style.mdRadius,
    this.getPlaceHolder,
    this.fit = .cover,
    this.alignment = .center,
    this.cacheWidth,
  });

  final String? src;
  final double width;
  final double height;
  final ImageType type;
  final Duration fadeOutDuration;
  final Duration fadeInDuration;
  final int quality;
  final BorderRadius borderRadius;
  final ValueGetter<Widget>? getPlaceHolder;
  final BoxFit fit;
  final Alignment alignment;
  final bool? cacheWidth;

  static Color? reduceLuxColor = prefs.reduceLuxColor;
  static bool reduce = false;

  @override
  Widget build(BuildContext context) {
    final isEmote = type == ImageType.emote;
    final isAvatar = type == ImageType.avatar;
    if (src?.isNotEmpty == true) {
      Widget child = _buildImage(context, isEmote: isEmote, isAvatar: isAvatar);
      if (isEmote) {
        return child;
      } else if (isAvatar) {
        return ClipOval(child: child);
      } else {
        return ClipRRect(borderRadius: borderRadius, child: child);
      }
    } else {
      return getPlaceHolder?.call() ??
          _placeholder(context, isEmote: isEmote, isAvatar: isAvatar);
    }
  }

  Widget _buildImage(
    BuildContext context, {
    required bool isEmote,
    required bool isAvatar,
  }) {
    int? memCacheWidth, memCacheHeight;
    if (cacheWidth ?? width <= height) {
      memCacheWidth = width.cacheSize(context);
    } else {
      memCacheHeight = height.cacheSize(context);
    }
    return CachedNetworkImage(
      gaplessPlayback: true,
      imageUrl: thumbnailUrl(src, quality),
      width: width,
      height: height,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      fit: fit,
      alignment: alignment,
      fadeOutDuration: fadeOutDuration,
      fadeInDuration: fadeInDuration,
      filterQuality: FilterQuality.low,
      placeholder: (_, _) =>
          getPlaceHolder?.call() ??
          _placeholder(context, isEmote: isEmote, isAvatar: isAvatar),
      errorBuilder: (_, _, _) =>
          (isEmote ? getPlaceHolder?.call() : null) ??
          _placeholder(context, isEmote: isEmote, isAvatar: isAvatar),
      colorBlendMode: reduce ? BlendMode.modulate : null,
      color: reduce ? reduceLuxColor : null,
    );
  }

  Widget _placeholder(
    BuildContext context, {
    required bool isEmote,
    required bool isAvatar,
  }) {
    final shade = reduce ? reduceLuxColor : null;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: isAvatar ? BoxShape.circle : BoxShape.rectangle,
          color: ColorScheme.of(context).onInverseSurface.withValues(alpha: .4),
          borderRadius: isEmote || isAvatar ? null : borderRadius,
          // Paint the placeholder with its background so the decoration can
          // supply the clip without an extra image widget and clipping layer.
          image: DecorationImage(
            image: ResizeImage.resizeIfNeeded(
              width.cacheSize(context),
              null,
              AssetImage(isAvatar ? Assets.avatarPlaceHolder : Assets.loading),
            ),
            fit: BoxFit.scaleDown,
            colorFilter: shade == null
                ? null
                : ColorFilter.mode(shade, BlendMode.modulate),
          ),
        ),
      ),
    );
  }
}
