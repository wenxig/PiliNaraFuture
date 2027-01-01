import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space/top.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

class CollectionArt extends StatelessWidget {
  const CollectionArt(
    this.image, {
    super.key,
    this.header = false,
    this.play = false,
  });

  final TopImage image;
  final bool header;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final alignment = header ? Alignment(0, image.dy) : Alignment.center;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: .expand,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.cacheSize(context);
            final url = (header ? image.header : image.fullCover).http2https;
            return CachedNetworkImage(
              imageUrl: url,
              memCacheWidth: width,
              fit: .cover,
              alignment: alignment,
              fadeInDuration: reduced ? .zero : AppMotion.feedback,
              fadeOutDuration: .zero,
              placeholder: (_, _) => const SizedBox.expand(),
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            );
          },
        ),
        if (play &&
            !reduced &&
            image.video != null &&
            (ModalRoute.isCurrentOf(context) ?? true) &&
            TickerMode.valuesOf(context).enabled)
          _MotionCover(
            key: ValueKey(image.video),
            image: image,
            alignment: alignment,
            header: header,
          ),
      ],
    );
  }
}

class CollectionShade extends StatelessWidget {
  const CollectionShade({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: .topCenter,
        end: .bottomCenter,
        colors: [
          ColorScheme.of(context).surface.withValues(alpha: .72),
          Colors.transparent,
          Colors.transparent,
          Colors.black87,
        ],
        stops: const [0, .4, .65, 1],
      ),
    ),
  );
}

/// Keep both decode widths fixed throughout the flight. Resizing the cache
/// key on every frame would repeatedly decode the same cover.
class CollectionFlight extends StatelessWidget {
  const CollectionFlight({
    super.key,
    required this.image,
    required this.progress,
    required this.headerWidth,
    required this.cardWidth,
  });
  final TopImage image;
  final Animation<double> progress;
  final double headerWidth;
  final double cardWidth;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    child: FadeTransition(
      opacity: progress,
      child: CachedNetworkImage(
        imageUrl: image.fullCover.http2https,
        memCacheWidth: cardWidth.cacheSize(context),
        fit: .cover,
        fadeInDuration: Duration.zero,
        placeholder: (_, _) => const SizedBox.expand(),
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ),
    ),
    builder: (context, child) => ClipRRect(
      borderRadius: BorderRadius.circular(15 * progress.value),
      child: Stack(
        fit: .expand,
        children: [
          CachedNetworkImage(
            imageUrl: image.header.http2https,
            memCacheWidth: headerWidth.cacheSize(context),
            fit: .cover,
            alignment: Alignment(0, image.dy * (1 - progress.value)),
            fadeInDuration: Duration.zero,
            placeholder: (_, _) => const SizedBox.expand(),
            errorBuilder: (_, _, _) => const SizedBox.expand(),
          ),
          child!,
          Opacity(opacity: 1 - progress.value, child: const CollectionShade()),
        ],
      ),
    ),
  );
}

class _MotionCover extends StatefulWidget {
  const _MotionCover({
    super.key,
    required this.image,
    required this.alignment,
    required this.header,
  });
  final bool header;
  final TopImage image;
  final Alignment alignment;

  @override
  State<_MotionCover> createState() => _MotionCoverState();
}

class _MotionCoverState extends State<_MotionCover> {
  Player? _player;
  VideoController? _controller;
  bool _muted = true;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => _player?.pause(),
      onResume: () => _player?.play(),
    );
    _start();
  }

  Future<void> _start() async {
    Player? player;
    try {
      player = await Player.create();
      if (!mounted) return;
      final controller = await VideoController.create(player);
      if (!mounted) return;
      player
        ..setMediaHeader(referer: HttpString.baseUrl)
        ..setProperty('loop-file', 'inf');
      await player.setVolume(0);
      if (!mounted) return;
      final url = widget.image.video!;
      await player.openMedia(
        Media(url, extras: NetworkProxy.mediaOptions(url)),
        play: false,
      );
      if (!mounted) return;
      _player = player;
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        await player.play();
      }
      if (!mounted) return;
      setState(() => _controller = controller);
    } catch (_) {
      // The still cover remains visible if playback is unavailable.
    } finally {
      if (_player != player) await player?.dispose();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return Stack(
      fit: .expand,
      children: [
        IgnorePointer(
          child: FittedBox(
            fit: .cover,
            alignment: widget.alignment,
            clipBehavior: .hardEdge,
            child: SimpleVideo(
              controller: controller,
              fill: Colors.transparent,
            ),
          ),
        ),
        if (widget.image.hasSound)
          Positioned(
            top: widget.header ? null : 2,
            bottom: widget.header ? 58 : null,
            right: 2,
            child: IconButton(
              tooltip: _muted
                  ? tr('collection.unmute')
                  : tr('models.actionType.mute'),
              onPressed: () {
                setState(() => _muted = !_muted);
                _player?.setVolume(_muted ? 0 : 100);
              },
              icon: CircleAvatar(
                radius: 15,
                backgroundColor: Colors.black54,
                child: Icon(
                  _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
