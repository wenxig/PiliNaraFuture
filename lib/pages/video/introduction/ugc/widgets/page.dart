import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/features/video/presentation/episode_scrolls.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class PagePanel extends StatefulWidget {
  const PagePanel({
    super.key,
    this.parts,
    this.bvid,
    this.cover,

    this.isCurr,
    this.cidSet,
    this.onDownload,

    this.onBack,
    this.showList = true,

    this.showEpisodes,
    required this.ugcIntroController,
  });

  final String? bvid;
  final String? cover;
  final List<Part>? parts;

  final bool? isCurr;
  final Set<int>? cidSet;
  final bool Function(Part part)? onDownload;

  final bool showList; // ugc side panel
  final VoidCallback? onBack; // episode panel

  final ShowEpisodes? showEpisodes;
  final UgcIntroController ugcIntroController;

  @override
  State<PagePanel> createState() => _PagePanelState();
}

class _PagePanelState extends State<PagePanel> {
  final _scrolls = EpisodeScrolls();
  EffectCleanup? _selection;
  UgcIntroController get _ugcController => widget.ugcIntroController;
  bool get _isCurr => widget.parts == null;
  List<Part> get _parts =>
      widget.parts ?? _ugcController.directory.peek().parts.items;
  int get _index => _isCurr
      ? _ugcController.partIndex
      : _parts.indexWhere((item) => item.cid == _ugcController.cid.peek());
  ColorScheme get colorScheme => ColorScheme.of(context);

  @override
  void didUpdateWidget(PagePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.parts != oldWidget.parts ||
        widget.ugcIntroController != oldWidget.ugcIntroController ||
        widget.showList != oldWidget.showList ||
        widget.isCurr != oldWidget.isCurr) {
      _reset();
    }
  }

  @override
  void dispose() {
    _selection?.call();
    _scrolls.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _jumpToCurrent({required bool animate}) {
    if (!widget.showList || !(_isCurr || widget.isCurr == true)) return;
    _scrolls.reveal(
      0,
      animate: animate,
      target: (position) {
        final index = _index;
        if (index < 0 || index >= _parts.length) return null;
        return calcPageItemOffset(
          index: index,
          itemCount: _parts.length,
          viewportDimension: position.viewportDimension,
        );
      },
    );
  }

  void _reset() {
    _selection?.call();
    _selection = null;
    _scrolls.cancel();
    if (_isCurr) {
      var video = _ugcController.bvid;
      _selection = _ugcController.directory.listenChanges((_) {
        if (!mounted) return;
        setState(() {});
        _jumpToCurrent(animate: video == _ugcController.bvid);
        video = _ugcController.bvid;
      });
    }
    _jumpToCurrent(animate: false);
  }

  @override
  Widget build(BuildContext context) {
    if (_parts.isEmpty) return const SizedBox.shrink();
    final child = widget.showList
        ? SizedBox(
            height: 45,
            child: ListView.builder(
              padding: .zero,
              itemExtent: kPageItemExtent,
              itemCount: _parts.length,
              scrollDirection: .horizontal,
              controller: _scrolls.controller(0),
              physics: const AlwaysScrollableScrollPhysics(),
              itemBuilder: (context, index) => _buildItem(index),
            ),
          )
        : null;

    if (widget.showEpisodes != null) {
      final header = Padding(
        padding: const .only(top: 8, bottom: 2),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(tr('pages.video.introduction.ugc.widgets.page.text_b937aa80')),
            Expanded(
              child: Text(
                tr('pages.video.introduction.ugc.widgets.page.text_71586ed9', [
                  _parts.elementAtOrNull(_index)?.part,
                ]),
                overflow: .ellipsis,
                style: TextStyle(fontSize: 12, color: colorScheme.outline),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 34,
              child: TextButton(
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(.zero),
                ),
                onPressed: () => widget.showEpisodes!(type: .part),
                child: Text(
                  tr(
                    'pages.video.introduction.ugc.widgets.page.text_c092b8d1',
                    [_parts.length],
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      );
      if (widget.showList) {
        return Column(children: [header, child!]);
      }
      return header;
    }

    return child!;
  }

  Widget _buildItem(int index) {
    final isCurr = (_isCurr || widget.isCurr == true) && _index == index;
    final item = _parts[index];
    return Container(
      width: kPageItemExtent,
      margin: index != _parts.length - 1 ? const .only(right: 10) : null,
      child: Material(
        color: colorScheme.onInverseSurface,
        borderRadius: const .all(.circular(6)),
        child: InkWell(
          borderRadius: const .all(.circular(6)),
          onTap: () {
            if (widget.onDownload case final onDownload?) {
              if (onDownload(item) && mounted) {
                setState(() {});
              }
              return;
            }
            widget.onBack?.call();
            if (isCurr) return;
            _ugcController.onChangeEpisode(
              item
                ..bvid ??= widget.bvid
                ..cover ??= widget.cover,
              manual: true,
            );
          },
          child: Stack(
            clipBehavior: .none,
            children: [
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const .symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer.withValues(alpha: .7),
                    borderRadius: const .only(
                      topLeft: .circular(2),
                      bottomRight: .circular(6),
                    ),
                  ),
                  child: Text(
                    (item.page ?? index + 1).toString(),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const .symmetric(horizontal: 8),
                child: Align(
                  alignment: .centerLeft,
                  child: Text.rich(
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: TextStyle(
                      height: 1.1,
                      fontSize: 13,
                      color: isCurr
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                    strutStyle: const .new(height: 1.1, fontSize: 13),
                    TextSpan(
                      children: [
                        if (isCurr)
                          WidgetSpan(
                            alignment: .middle,
                            child: Padding(
                              padding: const .only(right: 6),
                              child: Image.asset(
                                Assets.livingStatic,
                                color: colorScheme.primary,
                                height: 12,
                                cacheHeight: 12.cacheSize(context),
                                semanticLabel: tr(
                                  'pages.video.introduction.ugc.widgets.page.semanticlabel_0c4880e3',
                                ),
                              ),
                            ),
                          )
                        else if (widget.cidSet?.contains(item.cid) ?? false)
                          WidgetSpan(
                            alignment: .middle,
                            child: Icon(
                              size: 13,
                              color: colorScheme.secondary.withValues(
                                alpha: .8,
                              ),
                              FontAwesomeIcons.circleDown,
                            ),
                          ),
                        TextSpan(text: item.part),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
