import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/spring.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

class ReplyResultPopover extends StatefulWidget {
  const ReplyResultPopover({
    super.key,
    required this.trigger,
    required this.details,
  });

  final Widget trigger;
  final Widget details;

  @override
  State<ReplyResultPopover> createState() => _ReplyResultPopoverState();
}

class _ReplyResultPopoverState extends State<ReplyResultPopover>
    with SingleTickerProviderStateMixin {
  final _menu = MenuController();
  AnimationController? _controller;
  AnimationController get _progress => _controller ??= AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    reverseDuration: AppMotion.press,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return RawMenuAnchor(
      controller: _menu,
      onOpenRequested: (_, show) {
        if (!_menu.isOpen) show();
        if (reduced) {
          _progress.animateTo(
            1,
            curve: AppMotion.out,
            duration: AppMotion.instant,
          );
        } else {
          _progress.animateWith(
            disclosureSpring(_progress.value, _progress.velocity, true),
          );
        }
      },
      onCloseRequested: (hide) {
        if (_progress.isAnimating &&
            _progress.status == AnimationStatus.reverse) {
          return;
        }
        (reduced
                ? _progress.animateBack(
                    0,
                    curve: AppMotion.out,
                    duration: AppMotion.instant,
                  )
                : _progress.animateBackWith(
                    disclosureSpring(
                      _progress.value,
                      _progress.velocity,
                      false,
                    ),
                  ))
            .then((_) {
              if (mounted && _progress.isDismissed) hide();
            });
      },
      overlayBuilder: (context, info) {
        final anchor = info.anchorRect;
        final size = info.overlaySize;
        final safe = MediaQuery.paddingOf(context);
        final width = math.min(
          236.0,
          math.max(1.0, size.width - safe.horizontal - 16),
        );
        final left = (anchor.center.dx - width / 2)
            .clamp(
              safe.left + 8,
              math.max(safe.left + 8, size.width - safe.right - width - 8),
            )
            .toDouble();
        final above = anchor.top - safe.top - 8;
        final below = size.height - anchor.bottom - safe.bottom - 8;
        final up = below < 160 && above > below;
        final origin = Alignment(
          ((anchor.center.dx - left) * 2 / width - 1).clamp(-1.0, 1.0),
          up ? 1 : -1,
        );
        return Positioned(
          left: left,
          width: width,
          top: up ? null : anchor.bottom,
          bottom: up ? size.height - anchor.top : null,
          child: TapRegion(
            groupId: info.tapRegionGroupId,
            onTapOutside: (_) => _menu.close(),
            child: AnimatedBuilder(
              animation: _progress,
              builder: (_, child) => MorphBody(
                open: _progress.status != AnimationStatus.reverse,
                progress: reduced ? 1 : _progress.value,
                origin: origin,
                child: FadeTransition(opacity: _progress, child: child),
              ),
              child: ScaleTransition(
                alignment: origin,
                scale: _progress.drive(
                  Tween(begin: reduced ? 1.0 : .94, end: 1.0),
                ),
                child: Material(
                  elevation: 4,
                  color: ColorScheme.of(context).surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(0, up ? above : below),
                    ),
                    child: SingleChildScrollView(child: widget.details),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: InkWell(
        onTap: () => _menu.isOpen && _progress.status != AnimationStatus.reverse
            ? _menu.close()
            : _menu.open(),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: widget.trigger,
        ),
      ),
    );
  }
}
