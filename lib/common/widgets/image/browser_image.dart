import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/http/browser_relay.dart';

// Match the constructor used by the native conditional export.
// ignore: non_constant_identifier_names
NetworkImage CachedNetworkImageProvider(
  String url, {
  // Browser requests use the relay's header policy.
  Map<String, String>? headers,
}) => NetworkImage(BrowserRelay.media(url));

/// Browser HTTP caching and Flutter's image cache replace the native file cache.
class CachedNetworkImage extends StatelessWidget {
  const CachedNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.color,
    this.colorBlendMode,
    this.memCacheWidth,
    this.memCacheHeight,
    this.placeholder,
    this.errorBuilder,
    this.gaplessPlayback = false,
    this.filterQuality = FilterQuality.medium,
    this.fadeInDuration = Duration.zero,
    this.fadeOutDuration = Duration.zero,
  });
  final String imageUrl;
  final double? width, height;
  final BoxFit? fit;
  final AlignmentGeometry alignment;
  final Color? color;
  final BlendMode? colorBlendMode;
  final int? memCacheWidth, memCacheHeight;
  final Widget Function(BuildContext, String)? placeholder;
  final ImageErrorWidgetBuilder? errorBuilder;
  final bool gaplessPlayback;
  final FilterQuality filterQuality;
  final Duration fadeInDuration, fadeOutDuration;
  @override
  Widget build(BuildContext context) => Image.network(
    BrowserRelay.media(imageUrl),
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    color: color,
    colorBlendMode: colorBlendMode,
    gaplessPlayback: gaplessPlayback,
    filterQuality: filterQuality,
    cacheWidth: memCacheWidth,
    cacheHeight: memCacheHeight,
    errorBuilder:
        errorBuilder ??
        (context, _, _) =>
            placeholder?.call(context, imageUrl) ?? const SizedBox.shrink(),
    frameBuilder: (context, child, frame, sync) {
      if (sync) return child;
      final content = frame == null
          ? placeholder?.call(context, imageUrl) ?? const SizedBox.shrink()
          : child;
      if (fadeInDuration == Duration.zero ||
          MediaQuery.disableAnimationsOf(context)) {
        return content;
      }
      return AnimatedSwitcher(
        switchInCurve: AppMotion.out,
        switchOutCurve: AppMotion.out.flipped,
        duration: fadeInDuration,
        reverseDuration: fadeOutDuration,
        child: content,
      );
    },
  );
}
