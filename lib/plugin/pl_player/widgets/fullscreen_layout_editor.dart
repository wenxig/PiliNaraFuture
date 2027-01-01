import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/player_bar.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/alignment_preview.dart';
import 'package:pilinarafuture/features/player/presentation/control_labels.dart';
import 'package:pilinarafuture/features/player/presentation/control_plane.dart';
import 'package:pilinarafuture/features/player/presentation/placement_toolbar.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/player_control_face.dart';

/// 全屏播放器布局编辑器。
///
/// 编辑器只在原播放器控件外加边框和勾选，控件本身不附带播放业务动作。
class FullscreenLayoutEditor extends StatefulWidget {
  const FullscreenLayoutEditor({
    super.key,
    required this.initial,
    required this.isMobile,
    required this.supportsPip,
    required this.onSave,
    this._title,
    this.removeSafeArea = false,
  });

  final FullscreenLayout initial;
  final bool isMobile;
  final bool supportsPip;
  final Future<void> Function(FullscreenLayout layout) onSave;
  final String? _title;
  String get title => _title ?? tr('player.layout.title');
  final bool removeSafeArea;

  @override
  State<FullscreenLayoutEditor> createState() => _FullscreenLayoutEditorState();
}

class _FullscreenLayoutEditorState extends State<FullscreenLayoutEditor> {
  late FullscreenLayout _draft = widget.initial;
  bool _saving = false;
  String? _error;
  PlayerLayoutControl? _dragging;
  ({PlayerLayoutControl control, bool after})? _hover;

  final _previewKey = GlobalKey();
  final _dockKey = GlobalKey();
  final _landing = ValueNotifier<DragLanding?>(null);
  ControlPlane? _activePlane;
  bool get _free => _draft.placement.enabled;
  bool get _busy => _saving || _dragging != null;

  @override
  void dispose() {
    _landing.dispose();
    super.dispose();
  }

  void _place(ControlPlacement placement) {
    if (_busy) return;
    setState(() {
      _draft = _draft.withPlacement(placement);
      _error = null;
    });
  }

  void _updateDrag(PlayerLayoutControl item, DragUpdateDetails event) {
    if (!mounted || _dragging != item || !_free) return;
    final box = _previewKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    final size = box.size;
    final point = box.globalToLocal(event.globalPosition);
    if (!(Offset.zero & size).contains(point)) {
      _landing.value = null;
      return;
    }
    final dock = _dockKey.currentContext?.findRenderObject();
    if (dock is RenderBox &&
        dock.hasSize &&
        (Offset.zero & dock.size).contains(
          dock.globalToLocal(event.globalPosition),
        )) {
      _landing.value = (placement: null, dock: true, size: size);
      return;
    }
    final prior = _landing.value;
    if (_activePlane?.size != size) _activePlane = ControlPlane(size, _draft);
    final target = _activePlane!.preview(
      item,
      point,
      snap: _draft.placement.snap,
      previous: prior?.size == size ? prior?.placement : null,
    );
    _landing.value = (placement: target, dock: false, size: size);
  }

  void _drop(DragTargetDetails<PlayerLayoutControl> details) {
    final item = details.data;
    final current = _landing.value;
    if (!mounted || _saving || _dragging != item || current == null || !_free) {
      return;
    }
    final box = _previewKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size != current.size) return;
    final position = current.placement;
    if (position == null && !current.dock) return;
    final next = _draft.placement.place(
      item,
      current.dock ? null : _activePlane!.position(position!.frame.center),
    );
    setState(() => _draft = _draft.withPlacement(next));
  }

  void _endDrag(PlayerLayoutControl item) {
    if (!mounted || _dragging != item) return;
    _landing.value = null;
    _activePlane = null;
    setState(() {
      _dragging = null;
      _hover = null;
    });
  }

  Widget _dragSource(PlayerLayoutControl item) {
    final face = _check(item, _face(item));
    return LongPressDraggable<PlayerLayoutControl>(
      data: item,
      maxSimultaneousDrags: _busy ? 0 : 1,
      delay: const Duration(milliseconds: 220),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () {
        if (mounted && !_busy) setState(() => _dragging = item);
      },
      onDragUpdate: _free ? (details) => _updateDrag(item, details) : null,
      onDraggableCanceled: (_, _) => _endDrag(item),
      onDragCompleted: () => _endDrag(item),
      feedback: _free
          ? const SizedBox.shrink()
          : Material(
              color: Colors.transparent,
              child: FractionalTranslation(
                translation: const Offset(-.5, -.5),
                child: Opacity(
                  opacity: .9,
                  child: _check(item, _face(item), feedback: true),
                ),
              ),
            ),
      childWhenDragging: Opacity(opacity: .2, child: face),
      child: face,
    );
  }

  Iterable<Widget> _floating(ControlPlane plane) sync* {
    for (final MapEntry(key: item, value: rect) in plane.frames.entries) {
      if (!_supported(item)) continue;
      yield Positioned.fromRect(
        key: ValueKey(item),
        rect: rect,
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: _dragSource(item)),
        ),
      );
    }
  }

  Widget _freeHint() {
    final message = _error ?? tr('player.layout.hint');
    return Reveal(
      visible:
          (_draft.placement.positions.isEmpty || _error != null) &&
          _dragging == null,
      child: Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _error == null ? Colors.white70 : Colors.redAccent,
              fontSize: 13,
              height: 1.55,
            ),
          ),
        ),
      ),
    );
  }

  bool get _isPortrait {
    final size = MediaQuery.sizeOf(context);
    return size.height >= size.width;
  }

  Color get _accent {
    final colors = Theme.of(context).colorScheme;
    return colors.brightness == Brightness.light
        ? colors.inversePrimary
        : colors.primary;
  }

  bool _supported(PlayerLayoutControl item) => switch (item) {
    .pin => !widget.isMobile,
    .pip => widget.supportsPip,
    _ => true,
  };

  Future<void> _save() async {
    if (_busy) return;
    final route = ModalRoute.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_draft);
      if (!mounted) return;
      if (route?.isCurrent == true) {
        Navigator.of(context).pop();
      } else if (route?.isActive == true) {
        setState(() => _saving = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = tr(
            'plugin.pl_player.widgets.fullscreen_layout_editor.label_f42a1238',
          );
        });
      }
    }
  }

  void _toggle(PlayerLayoutControl item) {
    if (!_busy) setState(() => _draft = _draft.toggle(item));
  }

  void _move(PlayerLayoutControl item, PlayerLayoutRegion region, int index) {
    if (_saving) return;
    setState(() {
      _draft = _draft.move(item, region, index);
      _hover = null;
    });
  }

  Widget _check(
    PlayerLayoutControl item,
    Widget child, {
    bool feedback = false,
  }) {
    final selected = _draft.shows(item);
    return Semantics(
      key: feedback ? null : ValueKey('layout-${item.name}'),
      label: tr(
        'plugin.pl_player.widgets.fullscreen_layout_editor.label_0a360dec',
        [item.label],
      ),
      toggled: selected,
      button: true,
      child: Tooltip(
        message:
            '${selected ? tr('plugin.pl_player.widgets.fullscreen_layout_editor.message_145219e7') : tr('plugin.pl_player.widgets.fullscreen_layout_editor.message_4e1449e7')}${item.label}',
        child: PressTarget(
          behavior: HitTestBehavior.opaque,
          onTap: _saving || feedback ? null : () => _toggle(item),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Opacity(
                opacity: selected ? 1 : 0.35,
                child: IgnorePointer(child: child),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: selected ? Colors.white70 : Colors.white30,
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -5,
                right: 0,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      selected ? Icons.check_circle : Icons.circle_outlined,
                      color: selected ? _accent : Colors.white70,
                      size: 13,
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

  Widget _slot(PlayerLayoutControl item, PlayerLayoutRegion region) {
    if (_free) return _dragSource(item);
    final vertical = region == .left || region == .right;
    return Builder(
      builder: (slotContext) => DragTarget<PlayerLayoutControl>(
        onWillAcceptWithDetails: (details) =>
            !_saving && details.data != item && details.data.accepts(region),
        onMove: (details) {
          if (!details.data.accepts(region) || details.data == item) return;
          final box = slotContext.findRenderObject()! as RenderBox;
          final offset = box.globalToLocal(details.offset);
          final after = vertical
              ? offset.dy > box.size.height / 2
              : offset.dx > box.size.width / 2;
          final hover = (control: item, after: after);
          if (_hover != hover) setState(() => _hover = hover);
        },
        onLeave: (_) {
          if (_hover?.control == item) setState(() => _hover = null);
        },
        onAcceptWithDetails: (details) => _move(
          details.data,
          region,
          _draft.items(region).indexOf(item) + (_hover?.after == true ? 1 : 0),
        ),
        builder: (context, candidates, rejected) {
          final hover = _hover;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              _dragSource(item),
              if (candidates.isNotEmpty && hover?.control == item)
                Positioned(
                  left: vertical || !hover!.after ? 0 : null,
                  right: vertical || hover!.after ? 0 : null,
                  top: !vertical || !hover!.after ? 0 : null,
                  bottom: !vertical || hover!.after ? 0 : null,
                  width: vertical ? null : 3,
                  height: vertical ? 3 : null,
                  child: ColoredBox(color: _accent),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _endSlot(PlayerLayoutRegion region) {
    final side = region == .left || region == .right;
    return DragTarget<PlayerLayoutControl>(
      onWillAcceptWithDetails: (details) =>
          !_saving && details.data.accepts(region),
      onAcceptWithDetails: (details) =>
          _move(details.data, region, _draft.items(region).length),
      builder: (context, candidates, rejected) => SizedBox(
        width: side ? 34 : 8,
        height: side ? 34 : 30,
        child: _dragging?.isSide != true && candidates.isEmpty
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: candidates.isEmpty ? Colors.white38 : _accent,
                  ),
                  borderRadius: const BorderRadius.all(Radius.circular(5)),
                ),
              ),
      ),
    );
  }

  Widget _region(PlayerLayoutRegion region) {
    final side = region == .left || region == .right;
    final items = _draft
        .items(region)
        .where(_supported)
        .where(_draft.docked)
        .toList();
    final children = [
      for (final item in items) _slot(item, region),
      if (items.isEmpty && !_free) _endSlot(region),
    ];
    return side
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 20,
            children: children,
          )
        : Row(mainAxisSize: MainAxisSize.min, children: children);
  }

  Widget _face(PlayerLayoutControl item) =>
      PlayerControlFace(control: item, bottomWidth: _isPortrait ? 35 : 42);

  Widget _standalone(PlayerLayoutControl item) => _check(
    item,
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: _face(item),
    ),
  );

  Widget _fixed(Widget child, String label, {double width = 42}) => Tooltip(
    message: tr(
      'plugin.pl_player.widgets.fullscreen_layout_editor.message_a97bf5c2',
      [label],
    ),
    child: SizedBox(width: width, height: 34, child: child),
  );

  Widget _header() {
    final header = _draft.items(PlayerLayoutRegion.header);
    final right = <Widget>[
      if (!_isPortrait) ...[
        _standalone(PlayerLayoutControl.battery),
        const SizedBox(width: 2),
        _standalone(PlayerLayoutControl.clock),
      ],
      for (final item in header.take(3).where(_supported).where(_draft.docked))
        _slot(item, PlayerLayoutRegion.header),
      for (final item in header.skip(3).where(_supported).where(_draft.docked))
        _slot(item, PlayerLayoutRegion.header),
      _fixed(
        const Icon(Icons.more_vert_outlined, size: 19, color: Colors.white),
        tr('plugin.pl_player.widgets.fullscreen_layout_editor.fixed_38844b13'),
      ),
    ];
    return PlayerBar(
      left: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _fixed(
            const Icon(
              FontAwesomeIcons.arrowLeft,
              size: 15,
              color: Colors.white,
            ),
            tr(
              'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_572cf45b',
            ),
          ),
          if (!_isPortrait)
            _fixed(
              const Icon(FontAwesomeIcons.house, size: 15, color: Colors.white),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_5ff221f0',
              ),
            ),
        ],
      ),
      title: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      right: Row(mainAxisSize: MainAxisSize.min, children: right),
    );
  }

  Widget _actions() => Align(
    alignment: Alignment.centerRight,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item
            in _draft
                .items(PlayerLayoutRegion.actions)
                .where(_supported)
                .where(_draft.docked))
          _slot(item, PlayerLayoutRegion.actions),
      ],
    ),
  );

  void _resetLayout() {
    if (_busy) return;
    setState(() {
      _draft = FullscreenLayout.defaults(isMobile: widget.isMobile);
      _error = null;
    });
  }

  void _cancel() {
    if (!_busy) Navigator.of(context).pop();
  }

  Widget _center() => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final width = constraints.maxWidth / scale;
      final height = constraints.maxHeight / scale;
      final compact =
          width < 190 || height < 110 || (width < 460 && height < 205);
      final reset = tr(
        'plugin.pl_player.widgets.fullscreen_layout_editor.text_ba2e93e7',
      );
      final cancel = tr(
        'plugin.pl_player.widgets.fullscreen_layout_editor.text_2cd0f3be',
      );
      final save = _saving
          ? tr(
              'plugin.pl_player.widgets.fullscreen_layout_editor.text_ff509c9b',
            )
          : tr(
              'plugin.pl_player.widgets.fullscreen_layout_editor.text_37b5a369',
            );
      final enable = tr('player.layout.free');
      void useCanvas() => _place(_draft.placement.configure(enabled: true));
      final outline = OutlinedButton.styleFrom(foregroundColor: Colors.white);
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      tr(
                        'plugin.pl_player.widgets.fullscreen_layout_editor.text_c73ee0db',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'plugin.pl_player.widgets.fullscreen_layout_editor.text_79faa715',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: compact ? 6 : 14),
            if (compact)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const ValueKey('placement-enable'),
                      tooltip: enable,
                      icon: const Icon(Icons.open_with),
                      color: _accent,
                      onPressed: _busy ? null : useCanvas,
                    ),
                    IconButton(
                      tooltip: reset,
                      icon: const Icon(Icons.settings_backup_restore),
                      color: Colors.white,
                      onPressed: _busy ? null : _resetLayout,
                    ),
                    IconButton(
                      tooltip: cancel,
                      icon: const Icon(Icons.close),
                      color: Colors.white,
                      onPressed: _busy ? null : _cancel,
                    ),
                    IconButton.filled(
                      key: const ValueKey('placement-save'),
                      style: IconButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.black,
                      ),
                      tooltip: save,
                      icon: const Icon(Icons.check),
                      onPressed: _busy ? null : _save,
                    ),
                  ],
                ),
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton.icon(
                    key: const ValueKey('placement-enable'),
                    style: TextButton.styleFrom(foregroundColor: _accent),
                    onPressed: _busy ? null : useCanvas,
                    icon: const Icon(Icons.open_with, size: 18),
                    label: Text(enable),
                  ),
                  OutlinedButton(
                    style: outline,
                    onPressed: _busy ? null : _resetLayout,
                    child: Text(reset),
                  ),
                  OutlinedButton(
                    style: outline,
                    onPressed: _busy ? null : _cancel,
                    child: Text(cancel),
                  ),
                  FilledButton(
                    key: const ValueKey('placement-save'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: _busy ? null : _save,
                    child: Text(save),
                  ),
                ],
              ),
          ],
        ),
      );
    },
  );

  Widget _progress() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 7),
    child: ProgressBar(
      progress: 38,
      total: 102,
      buffered: 64,
      barHeight: 3.5,
      thumbRadius: 7,
      baseBarColor: const Color(0x33FFFFFF),
      minHeight: widget.isMobile ? null : 23.5,
      progressBarColor: _accent,
      bufferedBarColor: _accent.withValues(alpha: 0.4),
      thumbColor: _accent,
      thumbGlowColor: _accent.withAlpha(80),
    ),
  );

  Widget _time() => DefaultTextStyle(
    style: TextStyle(
      color: Colors.white,
      fontFamily: 'Monospace',
      fontSize: widget.isMobile ? 10 : 12,
      height: 1.4,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('00:38'),
        Text('01:42', style: TextStyle(color: Color(0xFFD0D0D0))),
      ],
    ),
  );

  Widget _bottom() {
    final controls = _draft
        .items(PlayerLayoutRegion.bottom)
        .where(_supported)
        .where(_draft.docked)
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
      child: PlayerBar(
        left: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _fixed(
              const Center(
                child: AnimatedIcon(
                  icon: AnimatedIcons.play_pause,
                  progress: AlwaysStoppedAnimation(0),
                  size: 20,
                  color: Colors.white,
                ),
              ),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_c3396195',
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 32),
              child: FittedBox(fit: BoxFit.scaleDown, child: _time()),
            ),
            _fixed(
              const Icon(Icons.skip_previous, size: 22, color: Colors.white),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_9af8d848',
              ),
              width: _isPortrait ? 35 : 42,
            ),
            _fixed(
              const Icon(Icons.skip_next, size: 22, color: Colors.white),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_5598ae0e',
              ),
              width: _isPortrait ? 35 : 42,
            ),
          ],
        ),
        right: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _fixed(
              const Icon(Icons.comment_outlined, size: 19, color: Colors.white),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_cc6c505f',
              ),
              width: _isPortrait ? 35 : 42,
            ),
            _fixed(
              const Icon(CustomIcons.dm_on, size: 20, color: Colors.white),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_ecb5e756',
              ),
              width: _isPortrait ? 35 : 42,
            ),
            _fixed(
              const Icon(
                CustomIcons.dm_settings,
                size: 20,
                color: Colors.white,
              ),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_316cf8c1',
              ),
              width: _isPortrait ? 35 : 42,
            ),
            for (final item in controls) _slot(item, PlayerLayoutRegion.bottom),
            _fixed(
              const Icon(Icons.fullscreen_exit, size: 24, color: Colors.white),
              tr(
                'plugin.pl_player.widgets.fullscreen_layout_editor.fixed_0f1505b6',
              ),
              width: _isPortrait ? 35 : 42,
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview() => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (size.isEmpty || !size.isFinite) return const SizedBox.shrink();
      final plane = ControlPlane(size, _draft);
      return DragTarget<PlayerLayoutControl>(
        hitTestBehavior: HitTestBehavior.opaque,
        onWillAcceptWithDetails: (_) => _free && !_saving,
        onAcceptWithDetails: _drop,
        builder: (_, _, _) => Stack(
          key: _previewKey,
          children: [
            Positioned.fill(
              top: plane.area.top,
              bottom: plane.area.top,
              left: 76,
              right: 76,
              child: _free ? _freeHint() : _center(),
            ),
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: (plane.area.top - 12).clamp(0, double.infinity),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: size.width.clamp(
                      _isPortrait ? 460 : 600,
                      double.infinity,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _header(),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: _isPortrait ? 42 : 84,
                                  right: 8,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _standalone(PlayerLayoutControl.online),
                                      _standalone(PlayerLayoutControl.dmCount),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            _actions(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 34),
                child: _region(PlayerLayoutRegion.left),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 34),
                child: _region(PlayerLayoutRegion.right),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_free)
                    PlacementToolbar(
                      placement: _draft.placement,
                      saving: _saving,
                      offerDock:
                          _dragging != null &&
                          _draft.placement.floating(_dragging!),
                      landing: _landing,
                      dockKey: _dockKey,
                      onChange: _place,
                      onSave: _save,
                      onCancel: _cancel,
                      accent: _accent,
                    )
                  else
                    _progress(),
                  if (_free) const SizedBox(height: 6),
                  _bottom(),
                ],
              ),
            ),
            if (_free) ...[
              ..._floating(plane),
              if (_dragging case final item?)
                Positioned.fill(
                  child: AlignmentPreview(
                    plane: plane,
                    landing: _landing,
                    color: _accent,
                    snap: _draft.placement.snap,
                    child: _check(item, _face(item), feedback: true),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          if (event is KeyDownEvent && !_saving) Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: ViewSafeArea(
          top: widget.isMobile && _isPortrait && !widget.removeSafeArea,
          left: !widget.removeSafeArea,
          right: !widget.removeSafeArea,
          child: _preview(),
        ),
      ),
    ),
  );
}
