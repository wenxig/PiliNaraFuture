import 'dart:ui' show SemanticsRole;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';

class RankTabs extends StatefulWidget {
  const RankTabs({
    super.key,
    required this.controller,
    required this.onTap,
    required this.centerOffset,
  });

  final TabController controller;
  final ValueChanged<int> onTap;
  final double Function() centerOffset;

  @override
  State<RankTabs> createState() => _RankTabsState();
}

class _RankTabsState extends State<RankTabs> {
  final _scroll = ScrollController();
  final _keys = [for (final _ in RankType.values) GlobalKey()];
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.controller.index;
    widget.controller.addListener(_onSelection);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _centerTab(animate: false),
    );
  }

  @override
  void didUpdateWidget(RankTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onSelection);
      widget.controller.addListener(_onSelection);
      _onSelection();
    }
  }

  void _onSelection() {
    if (_index == widget.controller.index) return;
    _index = widget.controller.index;
    _centerTab(animate: true);
  }

  void _centerTab({required bool animate}) {
    if (!mounted || !_scroll.hasClients) return;
    final target = _keys[_index].currentContext?.findRenderObject();
    if (target == null || !target.attached) return;
    final centered = RenderAbstractViewport.of(target)
        .getOffsetToReveal(target, 0.5)
        .offset;
    final position = _scroll.position;
    final offset = (centered + widget.centerOffset()).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (animate && !MediaQuery.disableAnimationsOf(context)) {
      _scroll.animateTo(
        offset,
        duration: AppMotion.layout,
        curve: Curves.ease,
      );
    } else {
      _scroll.jumpTo(offset);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSelection);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tabTheme = TabBarTheme.of(context);
    final selected = tabTheme.labelColor ?? theme.colorScheme.primary;
    final unselected =
        tabTheme.unselectedLabelColor ?? theme.colorScheme.onSurfaceVariant;
    return Align(
      alignment: Alignment.topCenter,
      widthFactor: 1,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
        child: SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 105,
          ),
          child: Semantics(
            role: SemanticsRole.tabBar,
            child: AnimatedBuilder(
              animation: widget.controller.animation!,
              builder: (context, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final tab in RankType.values)
                    _tab(tab, theme, tabTheme, selected, unselected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(
    RankType tab,
    ThemeData theme,
    TabBarThemeData tabTheme,
    Color selected,
    Color unselected,
  ) {
    final progress = widget.controller.animation!.value - tab.index;
    final weight = 1.0 - progress.abs().clamp(0.0, 1.0);
    final style = TextStyle.lerp(
      tabTheme.unselectedLabelStyle ?? theme.textTheme.titleSmall,
      tabTheme.labelStyle ?? theme.textTheme.titleSmall,
      weight,
    )!;
    return Semantics(
      key: _keys[tab.index],
      role: SemanticsRole.tab,
      selected: widget.controller.index == tab.index,
      child: InkWell(
        onTap: () {
          widget.controller.animateTo(tab.index);
          widget.onTap(tab.index);
        },
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Padding(
                padding:
                    tabTheme.labelPadding ??
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
                child: SizedBox(
                  width: 51,
                  child: Center(
                    child: Text(
                      tab.label,
                      style: style.copyWith(
                        fontSize: 15,
                        color: Color.lerp(unselected, selected, weight),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (weight > 0)
              Positioned.fill(
                child: Align(
                  alignment: progress > 0
                      ? Alignment.bottomLeft
                      : Alignment.topLeft,
                  child: FractionallySizedBox(
                    heightFactor: weight,
                    child: SizedBox(
                      width: 3,
                      child: ColoredBox(
                        color:
                            tabTheme.indicatorColor ??
                            theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
