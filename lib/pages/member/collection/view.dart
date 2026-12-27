import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/press_feedback.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space/collection_top_simple.dart';
import 'package:pilinarafuture/models_new/space/space/top.dart';
import 'package:pilinarafuture/pages/member/collection/art.dart';
import 'package:pilinarafuture/pages/member/collection/pager.dart';
import 'package:pilinarafuture/utils/page_utils.dart';

class CollectionArgs {
  const CollectionArgs({
    required this.mid,
    required this.isOwner,
    required this.collection,
    required this.initialPage,
    required this.onSelected,
    this.pullVelocity,
  });
  final int mid;
  final bool isOwner;
  final CollectionTopSimple collection;
  final int initialPage;
  final double? pullVelocity;
  final ValueChanged<int> onSelected;
}

class _Section {
  final items = <TopImage>[];
  CollectionCursor? cursor;
  int? total;
  bool loading = false;
  bool failed = false;
  bool private = false;
  bool get complete => total != null && cursor == null;
}

class CollectionHall extends StatefulWidget {
  const CollectionHall({
    super.key,
    required this.args,
    this.load = MemberHttp.collection,
    this.openDetail = PageUtils.handleWebview,
  });
  final CollectionArgs args;
  final Future<CollectionPage> Function({
    required int mid,
    required int orderType,
    required bool gifts,
    CollectionCursor? cursor,
  })
  load;
  final ValueChanged<String> openDetail;

  @override
  State<CollectionHall> createState() => _CollectionHallState();
}

class _CollectionHallState extends State<CollectionHall> {
  final _shop = _Section();
  final _gifts = _Section();
  late _Section _active = _shop;
  late final _scroll = ScrollController()..addListener(_more);
  List<TopImage> get _images => widget.args.collection.images;
  late final _pager = PageController(
    initialPage: widget.args.initialPage.clamp(
      0,
      math.max(0, _images.length - 1),
    ),
    viewportFraction: .64,
  );

  late final _selected = ValueNotifier(_pager.initialPage);

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _more() {
    if (mounted &&
        _scroll.hasClients &&
        _scroll.position.extentAfter < 360 &&
        !_active.failed) {
      _load();
    }
  }

  Future<void> _load() async {
    final section = _active;
    if (section.loading || section.complete) return;
    setState(() {
      section
        ..loading = true
        ..failed = false;
    });
    try {
      final result = await widget.load(
        mid: widget.args.mid,
        orderType: widget.args.collection.orderType,
        gifts: section == _gifts,
        cursor: section.cursor,
      );
      if (!mounted) return;
      section
        ..private = !result.isPublic && !widget.args.isOwner
        ..total = result.total;
      if (section.private) {
        section.items.clear();
        section.cursor = null;
      } else {
        section.items.addAll(result.items);
        section.cursor = result.next == section.cursor ? null : result.next;
      }
    } catch (_) {
      section.failed = true;
    } finally {
      if (mounted) {
        setState(() => section.loading = false);
        if (section == _active && !section.failed && !section.complete) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _more());
        }
      }
    }
  }

  void _select(_Section section) {
    if (_active == section) return;
    setState(() => _active = section);
    if (section.total == null) _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _more());
  }

  @override
  void dispose() {
    _selected.dispose();
    _pager.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Widget _heading(String label, int? count) => Text.rich(
    TextSpan(
      text: label,
      children: [
        if (count != null)
          TextSpan(
            text: '  $count',
            style: TextStyle(
              fontSize: 14,
              fontWeight: .w500,
              color: ColorScheme.of(context).onSurfaceVariant,
            ),
          ),
      ],
    ),
    style: const TextStyle(fontWeight: .w700, fontSize: 17, height: 1.3),
  );

  Widget _featuredArt(int index, Widget art, double cardWidth, bool reduced) {
    final velocity = widget.args.pullVelocity;
    if (reduced || velocity == null) return art;
    final image = _images[index];
    final headerWidth = MediaQuery.widthOf(context);
    return ValueListenableBuilder(
      valueListenable: _selected,
      child: Hero(
        tag: image.fullCover,
        curve: _CoverSpring(velocity),
        reverseCurve: Curves.easeInOut,
        createRectTween: (a, b) => RectTween(begin: a, end: b),
        flightShuttleBuilder: (_, progress, _, _, _) => CollectionFlight(
          image: image,
          progress: progress,
          headerWidth: headerWidth,
          cardWidth: cardWidth,
        ),
        child: art,
      ),
      builder: (_, selected, child) =>
          HeroMode(enabled: selected == index, child: child!),
    );
  }

  Widget _featured(double width, double scale) {
    final scheme = ColorScheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final cardWidth = width * _pager.viewportFraction - 28;
    return ValueListenableBuilder(
      valueListenable: _selected,
      builder: (_, index, child) {
        final tone = _images[index].color;
        final tint = tone == null ? scheme.primary : Color(tone);
        return AnimatedContainer(
          duration: reduced ? Duration.zero : AppMotion.standard,
          curve: AppMotion.out,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: .5,
              colors: [tint.withValues(alpha: .36), tint.withValues(alpha: 0)],
            ),
          ),
          child: child,
        );
      },
      child: Center(
        child: SizedBox(
          width: width,
          child: CollectionPager(
            controller: _pager,
            images: _images,
            height: cardWidth * 1.5 + 44 + 68 * scale,
            onChanged: (index) {
              _selected.value = index;
              widget.args.onSelected(index);
            },
            builder: (_, index, art) => Padding(
              padding: const EdgeInsets.all(6),
              child: _CollectionCard(
                image: _images[index],
                art: _featuredArt(index, art, cardWidth, reduced),
                featured: true,
                openDetail: widget.openDetail,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(_Section section, String text) {
    final selected = section == _active;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: () => _select(section),
        style: TextButton.styleFrom(
          backgroundColor: selected
              ? ColorScheme.of(context).secondaryContainer
              : null,
          foregroundColor: selected
              ? ColorScheme.of(context).onSecondaryContainer
              : ColorScheme.of(context).onSurfaceVariant,
          minimumSize: const Size(44, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 13, fontWeight: .w600),
        ),
        child: Text(text),
      ),
    );
  }

  Widget _footer() {
    if (_active.loading) {
      return const Center(
        child: SizedBox(width: 80, child: LinearProgressIndicator()),
      );
    }
    if (_active.failed) {
      return Center(
        child: TextButton.icon(
          icon: const Icon(Icons.refresh),
          onPressed: _load,
          label: Text(tr('collection.retry')),
        ),
      );
    }
    if (_active.items.isNotEmpty) return const SizedBox.shrink();
    return Text(
      _active.private
          ? tr('collection.private')
          : _active == _gifts
          ? tr('collection.no_gifts')
          : tr('collection.no_shop'),
      textAlign: .center,
      style: TextStyle(color: ColorScheme.of(context).onSurfaceVariant),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.args.isOwner ? tr('collection.mine') : tr('collection.theirs'),
        ),
        centerTitle: true,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final stage = math.min(width, 504.0);
                final columns = (width / 184).round().clamp(2, 6);
                final tileWidth = (width - 32 - 12 * (columns - 1)) / columns;
                return CustomScrollView(
                  controller: _scroll,
                  slivers: [
                    if (_images.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                          child: _heading(
                            tr('collection.featured'),
                            _images.length,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(child: _featured(stage, scale)),
                    ],
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Wrap(
                          alignment: .spaceBetween,
                          crossAxisAlignment: .center,
                          spacing: 8,
                          children: [
                            _heading(tr('collection.all'), _shop.total),
                            Wrap(
                              children: [
                                _tab(_shop, tr('collection.shop')),
                                _tab(_gifts, tr('collection.gifts')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16,
                          mainAxisExtent: tileWidth * 1.45 + 24 + 40 * scale,
                        ),
                        itemCount: _active.items.length,
                        itemBuilder: (_, index) {
                          final image = _active.items[index];
                          return _CollectionCard(
                            image: image,
                            art: CollectionArt(image),
                            openDetail: widget.openDetail,
                          );
                        },
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: _footer(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.image,
    required this.art,
    required this.openDetail,
    this.featured = false,
  });
  final TopImage image;
  final Widget art;
  final ValueChanged<String> openDetail;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.of(context);
    final url = image.detailUrl;
    final tint = image.color == null ? scheme.primary : Color(image.color!);
    final surface = Color.alphaBlend(
      tint.withValues(alpha: featured ? .13 : .09),
      scheme.surfaceContainer,
    );
    final radius = BorderRadius.circular(featured ? 22 : 16);
    final number = image.number;
    return PressFeedback(
      enabled: url != null,
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .44)),
        ),
        clipBehavior: .antiAlias,
        child: InkWell(
          onTap: url == null ? null : () => openDetail(url),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: featured
                      ? const EdgeInsets.fromLTRB(8, 8, 8, 0)
                      : EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(featured ? 15 : 0),
                    child: Stack(
                      fit: .expand,
                      children: [
                        art,
                        if (!featured && image.total > 0)
                          Positioned(
                            right: 8,
                            top: 8,
                            left: 8,
                            child: Align(
                              alignment: .centerRight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .68),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    tr('collection.owned', [
                                      image.owned,
                                      image.total,
                                    ]),
                                    maxLines: 1,
                                    overflow: .ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      height: 1.15,
                                      fontWeight: .w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    Text(
                      image.title,
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: TextStyle(
                        fontSize: featured ? 16 : 14,
                        height: 1.3,
                        fontWeight: .w700,
                      ),
                    ),
                    if (number.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: .center,
                        children: [
                          if (image.icon.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: ClipOval(
                                child: CachedNetworkImage(
                                  imageUrl: image.icon,
                                  width: 16,
                                  height: 16,
                                  memCacheWidth: 48,
                                  fit: .cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              number,
                              maxLines: 1,
                              overflow: .ellipsis,
                              style: TextStyle(
                                fontFamily: Assets.digitalNum,
                                height: 1.25,
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (featured && url != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: .center,
                        children: [
                          Flexible(
                            child: Text(
                              tr('collection.detail'),
                              overflow: .ellipsis,
                              maxLines: 1,
                              style: TextStyle(
                                color: scheme.primary,
                                fontSize: 13,
                                height: 1.35,
                                fontWeight: .w600,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: scheme.primary,
                          ),
                        ],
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
  }
}

// Critical damping over the route's 300 ms, with a bounded initial impulse.
class _CoverSpring extends Curve {
  const _CoverSpring(this.velocity);
  final double velocity;

  @override
  double transformInternal(double t) {
    final impulse = (velocity / 600).clamp(0.0, 5.0);
    double position(double x) => 1 - (1 + (7 - impulse) * x) * math.exp(-7 * x);
    return position(t) / position(1);
  }
}
