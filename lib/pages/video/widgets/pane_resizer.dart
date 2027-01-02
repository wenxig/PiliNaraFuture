import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/models/pane_geometry.dart';

class VideoPaneResizer extends StatefulWidget {
  const VideoPaneResizer({
    super.key,
    required this.enabled,
    required this.automaticWidth,
    this.minRightWidth = VideoPaneGeometry.defaultMinRightWidth,
    required this.hasIntro,
    required this.readRatio,
    required this.saveRatio,
    required this.readShowDragHandle,
    required this.saveShowDragHandle,
    required this.onSaveError,
    required this.builder,
  });

  final bool enabled;
  final double automaticWidth;
  final double minRightWidth;
  final bool hasIntro;
  final double? Function() readRatio;
  final Future<void> Function(double?) saveRatio;
  final bool Function() readShowDragHandle;
  final Future<void> Function(bool) saveShowDragHandle;
  final VoidCallback onSaveError;
  final Widget Function(double width, Size size, bool highlightRightPane)
  builder;

  @override
  State<VideoPaneResizer> createState() => VideoPaneResizerState();
}

class VideoPaneResizerState extends State<VideoPaneResizer> {
  static const _mobileHitWidth = 28.0;
  static const _mobileHitHeight = 72.0;

  late double? _savedRatio = widget.readRatio();
  late bool _savedShowDragHandle = widget.readShowDragHandle();
  double? _draftRatio;
  bool? _draftShowDragHandle;
  bool _editing = false;
  bool _dragging = false;
  bool _hovered = false;
  Timer? _hoverTimer;
  bool _pressed = false;
  bool _saving = false;
  double _dragOrigin = 0;
  double _dragWidth = 0;
  final Set<int> _pointers = {};
  bool _interrupted = false;
  VideoPaneGeometry? _geometry;
  DialogRoute<void>? _dialog;

  bool get canAdjust =>
      mounted && widget.enabled && (_geometry?.canResize ?? false);
  double? get _ratio => _editing ? _draftRatio : _savedRatio;
  bool get _showDragHandle => _editing && _draftShowDragHandle != null
      ? _draftShowDragHandle!
      : _savedShowDragHandle;

  bool _isMobile(BuildContext context) => switch (Theme.of(context).platform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };

  void _startHover() {
    _hoverTimer?.cancel();
    _hoverTimer = Timer(const Duration(milliseconds: 150), () {
      _hoverTimer = null;
      setState(() => _hovered = true);
    });
  }

  void _clearHover() {
    _hoverTimer?.cancel();
    _hoverTimer = null;
    _hovered = false;
  }

  @override
  void didUpdateWidget(VideoPaneResizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _cancelEditing();
    if (!_editing && !_saving) {
      _savedRatio = widget.readRatio();
      _savedShowDragHandle = widget.readShowDragHandle();
    }
  }

  void cancelEditing() {
    if (mounted) setState(_cancelEditing);
  }

  void _cancelEditing() {
    _editing = false;
    _dragging = false;
    _pressed = false;
    _draftShowDragHandle = null;
    _interrupted = true;
    final dialog = _dialog;
    _dialog = null;
    if (dialog != null) {
      // 可在布局或 dispose 中触发；只移除自己的 route，不关闭后来打开的页面。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = dialog.navigator;
        if (navigator != null && dialog.isActive) navigator.removeRoute(dialog);
      });
    }
  }

  @override
  void dispose() {
    _clearHover();
    _cancelEditing();
    super.dispose();
  }

  Future<void> _save(double? ratio, {bool? showDragHandle}) async {
    _saving = true;
    try {
      await widget.saveRatio(ratio);
      if (mounted) setState(() => _savedRatio = ratio);
      if (showDragHandle != null && showDragHandle != _savedShowDragHandle) {
        await widget.saveShowDragHandle(showDragHandle);
        if (mounted) setState(() => _savedShowDragHandle = showDragHandle);
      }
    } finally {
      _saving = false;
    }
  }

  Future<void> _finishDrag() async {
    if (!_dragging) return;
    final ratio = _draftRatio;
    setState(() {
      _dragging = false;
      _pressed = false;
    });
    try {
      await _save(ratio);
    } catch (_) {
      if (mounted) widget.onSaveError();
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  Future<void> showRatioDialog() async {
    if (!canAdjust || _dialog != null || _saving || _dragging) return;
    final geometry = _geometry!;
    final isMobile = _isMobile(context);
    setState(() {
      _savedRatio = widget.readRatio();
      _savedShowDragHandle = widget.readShowDragHandle();
      _draftRatio = _savedRatio;
      _draftShowDragHandle = _savedShowDragHandle;
      _editing = true;
    });
    late final DialogRoute<void> dialog;
    final navigator = Navigator.of(context, rootNavigator: true);
    dialog = appDialogRoute<void>(
      context: context,
      requestFocus: true,
      barrierColor: Colors.black12,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (context) => _PaneRatioDialog(
        geometry: geometry,
        initialRatio: _savedRatio,
        isMobile: isMobile,
        initialShowDragHandle: _savedShowDragHandle,
        onPreview: (ratio) {
          if (mounted && identical(_dialog, dialog)) {
            setState(() => _draftRatio = ratio);
          }
        },
        onPreviewShowDragHandle: (show) {
          if (mounted && identical(_dialog, dialog)) {
            setState(() => _draftShowDragHandle = show);
          }
        },
        onSave: (ratio, showDragHandle) async {
          if (!canAdjust || !identical(_dialog, dialog)) return;
          await _save(
            ratio,
            showDragHandle: isMobile ? showDragHandle : null,
          );
          if (dialog.isCurrent) dialog.navigator?.pop();
        },
      ),
    );
    _dialog = dialog;
    try {
      await navigator.push(dialog);
    } finally {
      if (mounted && identical(_dialog, dialog)) {
        setState(() {
          _dialog = null;
          _editing = false;
          _draftShowDragHandle = null;
        });
      }
    }
  }

  Widget _buildDragInteractive({
    required VideoPaneGeometry geometry,
    required double width,
    required Widget child,
  }) => Semantics(
    label: tr('pages.video.widgets.pane_resizer.text_6afd199c'),
    value: tr(
      'pages.video.widgets.pane_resizer.semanticformattercallback_ffbc7ee9',
      [(width / geometry.width * 100).round()],
    ),
    onTap: showRatioDialog,
    child: Listener(
      onPointerDown: (event) {
        if (_pointers.isEmpty) _interrupted = false;
        _pointers.add(event.pointer);
        if (_pointers.length > 1) cancelEditing();
      },
      onPointerUp: (event) => _pointers.remove(event.pointer),
      onPointerCancel: (event) {
        _pointers.remove(event.pointer);
        cancelEditing();
      },
      child: GestureDetector(
        key: const ValueKey('video-pane-divider'),
        behavior: HitTestBehavior.opaque,
        supportedDevices: const {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
        },
        onHorizontalDragDown: (_) {
          if (!_saving) setState(() => _pressed = true);
        },
        onHorizontalDragStart: (details) {
          if (_saving || _dialog != null || _interrupted) return;
          setState(() {
            _editing = _dragging = true;
            _draftRatio = geometry.ratioForWidth(width);
            _dragOrigin = details.globalPosition.dx;
            _dragWidth = width;
          });
        },
        onHorizontalDragUpdate: (details) {
          if (!_dragging) return;
          setState(() {
            _draftRatio = geometry.ratioForWidth(
              _dragWidth + details.globalPosition.dx - _dragOrigin,
            );
          });
        },
        onHorizontalDragEnd: (_) => _finishDrag(),
        onHorizontalDragCancel: () {
          if (!_saving) setState(_cancelEditing);
        },
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final geometry = VideoPaneGeometry(
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        automaticWidth: widget.automaticWidth,
        minRightWidth: widget.minRightWidth,
        minIntroHeight: widget.hasIntro
            ? VideoPaneGeometry.defaultMinIntroHeight
            : 0,
      );
      if (_geometry case final previous?) {
        if (!geometry.sameBounds(previous)) _cancelEditing();
      }
      _geometry = geometry;
      final active = canAdjust;
      final isMobile = _isMobile(context);
      if (!active || isMobile) _clearHover();
      final width = active ? geometry.leftWidth(_ratio) : widget.automaticWidth;
      final colorScheme = Theme.of(context).colorScheme;
      final mobileHandleVisible = active && isMobile && _showDragHandle;
      final mobileHandleActive = mobileHandleVisible && (_pressed || _dragging);
      Widget? overlay;
      if (active && !isMobile) {
        final highlighted = _hovered || _pressed || _dragging;
        overlay = Positioned(
          left: width,
          top: 0,
          bottom: 0,
          width: 10,
          child: SizedBox(
            height: constraints.maxHeight,
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              onEnter: (_) => _startHover(),
              onExit: (_) => setState(_clearHover),
              child: _buildDragInteractive(
                geometry: geometry,
                width: width,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      child: AnimatedContainer(
                        key: const ValueKey('video-pane-line'),
                        duration: _pressed || _dragging
                            ? Duration.zero
                            : AppMotion.duration(context, AppMotion.instant),
                        curve: Curves.easeOut,
                        width: highlighted ? 2 : 1,
                        color: highlighted
                            ? colorScheme.primary
                            : colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      } else if (mobileHandleVisible) {
        final hitLeft = (width - 8.0)
            .clamp(0.0, math.max(0.0, constraints.maxWidth - _mobileHitWidth))
            .toDouble();
        final hitTop = math.max(
          0.0,
          (constraints.maxHeight - _mobileHitHeight) / 2,
        );
        final pillCenterX = (width + 4.0 - hitLeft)
            .clamp(4.0, _mobileHitWidth - 4.0)
            .toDouble();
        overlay = Positioned(
          left: hitLeft,
          top: hitTop,
          width: _mobileHitWidth,
          height: _mobileHitHeight,
          child: _buildDragInteractive(
            geometry: geometry,
            width: width,
            child: Stack(
              children: [
                Positioned(
                  left: pillCenterX - 4,
                  top: 0,
                  bottom: 0,
                  width: 8,
                  child: Center(
                    child: AnimatedContainer(
                      key: const ValueKey('video-pane-handle'),
                      duration: AppMotion.duration(context, AppMotion.layout),
                      curve: mobileHandleActive
                          ? Curves.easeOutBack
                          : Curves.easeOutCubic,
                      width: mobileHandleActive ? 5 : 3,
                      height: mobileHandleActive ? 44 : 28,
                      decoration: BoxDecoration(
                        color: mobileHandleActive
                            ? colorScheme.primary
                            : colorScheme.outline.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.builder(width, constraints.biggest, mobileHandleActive),
          ?overlay,
        ],
      );
    },
  );
}

class _PaneRatioDialog extends StatefulWidget {
  const _PaneRatioDialog({
    required this.geometry,
    required this.initialRatio,
    required this.isMobile,
    required this.initialShowDragHandle,
    required this.onPreview,
    required this.onPreviewShowDragHandle,
    required this.onSave,
  });

  final VideoPaneGeometry geometry;
  final double? initialRatio;
  final bool isMobile;
  final bool initialShowDragHandle;
  final ValueChanged<double?> onPreview;
  final ValueChanged<bool> onPreviewShowDragHandle;
  final Future<void> Function(double?, bool) onSave;

  @override
  State<_PaneRatioDialog> createState() => _PaneRatioDialogState();
}

class _PaneRatioDialogState extends State<_PaneRatioDialog> {
  late double? _ratio = widget.initialRatio;
  late bool _showDragHandle = widget.initialShowDragHandle;
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(_ratio, _showDragHandle);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final geometry = widget.geometry;
    final value = geometry.leftWidth(_ratio) / geometry.width;
    final percent = (value * 100).round();
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        alignment: Alignment.bottomRight,
        scrollable: true,
        title: Text(tr('pages.video.widgets.pane_resizer.text_6afd199c')),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('pages.video.widgets.pane_resizer.text_942c9e0f', [
                  _ratio == null ? tr('pane.default') : '',
                  percent,
                  100 - percent,
                ]),
              ),
              Slider(
                autofocus: true,
                min: geometry.minRatio,
                max: geometry.maxRatio,
                value: value,
                label: '$percent%',
                semanticFormatterCallback: (value) => tr(
                  'pages.video.widgets.pane_resizer.semanticformattercallback_ffbc7ee9',
                  [(value * 100).round()],
                ),
                onChanged: _saving
                    ? null
                    : (value) {
                        setState(() => _ratio = value);
                        widget.onPreview(value);
                      },
              ),
              Text(tr('pages.video.widgets.pane_resizer.text_06504ab1')),
              if (widget.isMobile) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const ValueKey('video-pane-handle-switch'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr('sync.handle')),
                  value: _showDragHandle,
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() => _showDragHandle = value);
                          widget.onPreviewShowDragHandle(value);
                        },
                ),
              ],
              if (_failed)
                Text(
                  tr(
                    'plugin.pl_player.widgets.fullscreen_layout_editor.label_f42a1238',
                  ),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    setState(() => _ratio = null);
                    widget.onPreview(null);
                  },
            child: Text(tr('settings.reset')),
          ),
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: Text(tr('pages.video.widgets.pane_resizer.text_2cd0f3be')),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving
                  ? tr('pages.video.widgets.pane_resizer.text_a1a1720d')
                  : tr('pages.video.widgets.pane_resizer.text_c0b3fbff'),
            ),
          ),
        ],
      ),
    );
  }
}
