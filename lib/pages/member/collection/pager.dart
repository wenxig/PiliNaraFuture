import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/scroll_behavior.dart';
import 'package:pilinarafuture/models_new/space/space/top.dart';
import 'package:pilinarafuture/pages/member/collection/art.dart';

/// Both views play only the settled page, while its vertical section is visible.
class CollectionPager extends StatefulWidget {
  const CollectionPager({
    super.key,
    required this.images,
    required this.controller,
    required this.height,
    required this.builder,
    this.onChanged,
    this.header = false,
  });

  final List<TopImage> images;
  final PageController controller;
  final double height;
  final Widget Function(BuildContext, int, Widget) builder;
  final ValueChanged<int>? onChanged;
  final bool header;

  @override
  State<CollectionPager> createState() => _CollectionPagerState();
}

class _CollectionPagerState extends State<CollectionPager> {
  ScrollPosition? _scroll;
  late int _settled = widget.controller.initialPage;
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (_scroll != position) {
      _scroll?.removeListener(_checkVisibility);
      _scroll = position?..addListener(_checkVisibility);
      _checkVisibility();
    }
  }

  @override
  void didUpdateWidget(CollectionPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.height != oldWidget.height) _checkVisibility();
  }

  void _checkVisibility() {
    final visible =
        _scroll == null ||
        !_scroll!.hasPixels ||
        _scroll!.pixels < widget.height;
    if (_visible != visible) setState(() => _visible = visible);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_checkVisibility);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: widget.height,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: (event) {
          if (event.depth == 0) {
            final page = widget.controller.page?.round();
            if (page != null && page != _settled) {
              setState(() => _settled = page);
            }
          }
          return false;
        },
        child: PageView.builder(
          controller: widget.controller,
          onPageChanged: widget.onChanged,
          itemCount: widget.images.length,
          scrollBehavior: const NoOverscrollIndicator(),
          physics: widget.images.length == 1
              ? const NeverScrollableScrollPhysics()
              : reduced
              ? const ClampingScrollPhysics()
              : const BouncingScrollPhysics(),
          itemBuilder: (context, index) {
            final art = CollectionArt(
              widget.images[index],
              header: widget.header,
              play: _visible && _settled == index,
            );
            final child = widget.builder(context, index, art);
            if (widget.header || reduced) return child;
            return AnimatedBuilder(
              animation: widget.controller,
              child: child,
              builder: (_, child) {
                final controller = widget.controller;
                final page =
                    controller.hasClients &&
                        controller.position.hasContentDimensions
                    ? controller.page!
                    : controller.initialPage.toDouble();
                final distance = (page - index).abs().clamp(0.0, 1.0);
                return Transform.scale(scale: 1 - .1 * distance, child: child);
              },
            );
          },
        ),
      ),
    );
  }
}
