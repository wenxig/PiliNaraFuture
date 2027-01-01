import 'dart:math' as math;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/horizontal_adjustment.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/player/domain/double_tap_seek_layout.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/screen.dart';
import 'package:pilinarafuture/settings/seek.dart';
import 'package:pilinarafuture/settings/settings.dart';

class DoubleTapSeekZoneSettingPage extends StatefulWidget {
  const DoubleTapSeekZoneSettingPage({super.key});

  @override
  State<DoubleTapSeekZoneSettingPage> createState() =>
      _DoubleTapSeekZoneSettingPageState();
}

class _DoubleTapSeekZoneSettingPageState
    extends State<DoubleTapSeekZoneSettingPage> {
  /// 区域内动作提示的最小显示宽度：低于阈值时只显示色带
  static const double _zoneIconMinWidth = 32;
  static const double _zoneTextMinWidth = 84;

  final _preview = LandscapePreview();
  late final _draft = ValueNotifier(prefs.doubleTapLayout.draft);
  late final _backSeconds = prefs.doubleTapBackwardDuration;
  late final _aheadSeconds = prefs.doubleTapForwardDuration;
  bool _isLandscape = false;
  bool _saving = false;

  void _reset() => _draft.value = DoubleTapSeekLayout.defaults.draft;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final success = await saveLocalChange(
      () => prefs.saveSeekLayout(_draft.value.layout),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!success) return;
    SmartDialog.showToast(
      tr('pages.setting.pages.double_tap_seek_zone_setting.showtoast_1f95b54f'),
    );
    finishRoute(context, true);
  }

  void _restorePortrait() =>
      _preview.close(autoRotate: prefs.read(K.horizontalScreen));

  void _setLandscape(bool value) {
    if (_isLandscape == value) {
      return;
    }
    setState(() => _isLandscape = value);
    if (value) {
      _preview.enter(immersive: true);
    } else {
      _restorePortrait();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: AbsorbPointer(
        absorbing: _saving,
        child: EntryFade(
          key: ValueKey(_isLandscape),
          child: _isLandscape
              ? _buildLandscapeBody()
              : _buildPortraitBody(context),
        ),
      ),
    );
  }

  Widget _buildModeToggle() {
    return SegmentedButton<bool>(
      segments: [
        ButtonSegment(
          value: false,
          label: Text(
            tr(
              'pages.setting.pages.double_tap_seek_zone_setting.text_6a043ee0',
            ),
          ),
          icon: const Icon(Icons.stay_current_portrait, size: 18),
        ),
        ButtonSegment(
          value: true,
          label: Text(
            tr(
              'pages.setting.pages.double_tap_seek_zone_setting.text_bcfffb21',
            ),
          ),
          icon: const Icon(Icons.stay_current_landscape, size: 18),
        ),
      ],
      selected: {_isLandscape},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => _setLandscape(selection.first),
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0x331A73E8)
              : const Color(0x14FFFFFF),
        ),
        foregroundColor: const WidgetStatePropertyAll(Colors.white),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Color(0x33FFFFFF)),
        ),
      ),
    );
  }

  /// 竖屏预览：模拟真实半屏播放状态（顶部 16:9 视频区 + 下方视频页内容）

  Widget _back() => IconButton(
    onPressed: () => dismissRoute(context),
    tooltip: tr(
      'pages.setting.pages.double_tap_seek_zone_setting.tooltip_572cf45b',
    ),
    icon: const Icon(Icons.arrow_back, color: Colors.white),
  );

  Widget _actions({bool landscape = false}) => Wrap(
    alignment: WrapAlignment.end,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 4,
    children: [
      if (landscape)
        TextButton(
          onPressed: () => _setLandscape(false),
          child: Text(
            tr(
              'pages.setting.pages.double_tap_seek_zone_setting.text_6a043ee0',
            ),
          ),
        ),
      TextButton(
        onPressed: _reset,
        child: Text(
          tr('pages.setting.pages.double_tap_seek_zone_setting.text_cb5d682b'),
        ),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(
          tr('pages.setting.pages.double_tap_seek_zone_setting.text_a3030bf8'),
        ),
      ),
    ],
  );

  Widget _buildPortraitBody(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, bounds) {
        final height = math.max(440.0, bounds.maxHeight);
        final compact =
            bounds.maxWidth < MediaQuery.textScalerOf(context).scale(16) * 20;
        final column = Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  _back(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        'pages.setting.pages.double_tap_seek_zone_setting.text_976691bd',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!compact) _actions(),
                ],
              ),
            ),
            if (compact) _actions(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildModeToggle(),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _buildPortraitPreview(constraints),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height * .40),
              child: SingleChildScrollView(
                child: ValueListenableBuilder(
                  valueListenable: _draft,
                  builder: (_, draft, _) =>
                      _buildBottomPanel(context, draft.layout),
                ),
              ),
            ),
          ],
        );
        if (height == bounds.maxHeight) return column;
        return SingleChildScrollView(
          child: SizedBox(height: height, child: column),
        );
      },
    ),
  );

  Widget _buildPortraitPreview(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final videoHeight = math.min(
      width * 9 / 16,
      math.max(0.0, constraints.maxHeight - 24),
    );
    return Column(
      children: [
        SizedBox(
          width: width,
          height: videoHeight,
          child: _buildCanvas(width, videoHeight),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: ExcludeSemantics(
              child: RepaintBoundary(child: _buildMockVideoPage()),
            ),
          ),
        ),
      ],
    );
  }

  /// 模拟竖屏视频页：标题、作者、操作、简介与推荐占位，纯静态装饰
  Widget _buildMockVideoPage() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF0D0D0D),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white38,
                size: 20,
              ),
              const SizedBox(width: 6),
              Expanded(child: _mockBar(double.infinity, 14)),
              const SizedBox(width: 12),
              _mockBar(48, 14),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0x1FFFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _mockBar(96, 11),
                    const SizedBox(height: 6),
                    _mockBar(64, 9),
                  ],
                ),
              ),
              _mockBar(64, 24, radius: 999),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: Center(child: _mockBar(28, 10, radius: 999))),
              ],
            ],
          ),
          const SizedBox(height: 16),
          _mockBar(double.infinity, 10),
          const SizedBox(height: 8),
          FractionallySizedBox(
            widthFactor: 0.62,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _mockBar(double.infinity, 10),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                const Expanded(child: _MockVideoCard()),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _mockBar(double width, double height, {double radius = 6}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  /// 横屏预览：真实旋转后整页铺满，如全屏播放器

  Widget _buildLandscapeBody() => LayoutBuilder(
    builder: (context, bounds) => Stack(
      children: [
        Positioned.fill(child: _buildCanvas(bounds.maxWidth, bounds.maxHeight)),
        SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _back(),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: _overlayDecoration,
                    child: _actions(landscape: true),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: math.max(12.0, MediaQuery.paddingOf(context).bottom),
          child: IgnorePointer(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: _overlayDecoration,
                child: ValueListenableBuilder(
                  valueListenable: _draft,
                  builder: (_, draft, _) {
                    final layout = draft.layout;
                    return Text(
                      tr(
                        'pages.setting.pages.double_tap_seek_zone_setting.text_2b3481c1',
                        [
                          layout.backwardPercent,
                          layout.centerPercent,
                          layout.forwardPercent,
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  static final _overlayDecoration = BoxDecoration(
    color: const Color(0x99000000),
    borderRadius: BorderRadius.circular(999),
    border: Border.all(color: const Color(0x33FFFFFF)),
  );

  Widget _buildCanvas(double width, double height) {
    if (width <= 0 || height <= 0) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: _draft,
      builder: (context, draft, _) {
        final layout = draft.layout;
        final backwardWidth = width * draft.backward / 100;
        final centerWidth = width * draft.center / 100;
        final forwardWidth = width * draft.forward / 100;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF070707),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: backwardWidth,
                child: _PreviewSection(
                  color: const Color(0x332968ff),
                  child: _buildZoneContent(
                    width: backwardWidth,
                    icon: Icons.fast_rewind_rounded,
                    text: tr(
                      'pages.setting.pages.double_tap_seek_zone_setting.text_d0cb2382',
                      [_backSeconds],
                    ),
                    percent: layout.backwardPercent,
                  ),
                ),
              ),
              Positioned(
                left: backwardWidth,
                top: 0,
                bottom: 0,
                width: centerWidth,
                child: _PreviewSection(
                  color: const Color(0x22111111),
                  child: _buildCenterContent(
                    width: centerWidth,
                    percent: layout.centerPercent,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: forwardWidth,
                child: _PreviewSection(
                  color: const Color(0x33ff7a00),
                  child: _buildZoneContent(
                    width: forwardWidth,
                    icon: Icons.fast_forward_rounded,
                    text: tr(
                      'pages.setting.pages.double_tap_seek_zone_setting.text_04c51bdb',
                      [_aheadSeconds],
                    ),
                    percent: layout.forwardPercent,
                  ),
                ),
              ),

              _handle(left: true, width: width, side: draft.backward),
              _handle(left: false, width: width, side: draft.forward),
            ],
          ),
        );
      },
    );
  }

  Widget _handle({
    required bool left,
    required double width,
    required double side,
  }) {
    final label = left
        ? tr('pages.setting.pages.double_tap_seek_zone_setting.label_82aab8cd')
        : tr('pages.setting.pages.double_tap_seek_zone_setting.label_0fb53984');
    final span = math.min(
      width * DoubleTapSeekLayout.minCenterPercent / 100,
      64.0,
    );
    final boundary = width * (left ? side : 100 - side) / 100;
    // Keep the handle reachable at 1% without moving the real hit boundary.
    final start = (boundary - span / 2).clamp(0.0, width - span);
    return Positioned(
      left: start,
      top: 0,
      bottom: 0,
      width: span,
      child: HorizontalAdjustment(
        key: ValueKey(left ? 'seek-backward' : 'seek-forward'),
        label: label,
        value: side,
        min: DoubleTapSeekLayout.minSidePercent.toDouble(),
        max: DoubleTapSeekLayout.maxSidePercent.toDouble(),
        format: (v) => '${v.round()}%',
        unitsPerPixel: (left ? 100 : -100) / width,
        onChanged: (value) =>
            _draft.value = _draft.value.adjust(left: left, value: value),
        child: _PreviewHandle(label: label, line: boundary - start),
      ),
    );
  }

  /// 区域内容随宽度自适应：窄到一定程度只显示色带，模仿真实播放器中
  /// 过窄区域不足以承载双击提示的情况
  Widget? _buildZoneContent({
    required double width,
    required IconData icon,
    required String text,
    required int percent,
  }) {
    if (width < _zoneIconMinWidth) {
      return null;
    }
    final showText = width >= _zoneTextMinWidth;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: showText ? 24 : 18),
        if (showText) ...[
          const SizedBox(height: 6),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$percent%',
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ],
    );
  }

  Widget? _buildCenterContent({required double width, required int percent}) {
    if (width < _zoneIconMinWidth) {
      return null;
    }
    final showText = width >= _zoneTextMinWidth;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.play_arrow_rounded,
          color: Colors.white.withValues(alpha: 0.7),
          size: showText ? 40 : 24,
        ),
        if (showText) ...[
          const SizedBox(height: 4),
          Text(
            '$percent%',
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomPanel(BuildContext context, DoubleTapSeekLayout layout) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF111111),
        border: Border(top: BorderSide(color: Color(0x22FFFFFF))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'pages.setting.pages.double_tap_seek_zone_setting.text_4144a2af',
            ),
            style: TextStyle(
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              'pages.setting.pages.double_tap_seek_zone_setting.text_cdb13536',
            ),
            style: const TextStyle(color: Colors.white70, height: 1.45),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PercentChip(
                label: tr(
                  'pages.setting.pages.double_tap_seek_zone_setting.label_6a24b14f',
                ),
                value: layout.backwardPercent,
              ),
              _PercentChip(
                label: tr(
                  'pages.setting.pages.double_tap_seek_zone_setting.label_79f883a9',
                ),
                value: layout.centerPercent,
              ),
              _PercentChip(
                label: tr(
                  'pages.setting.pages.double_tap_seek_zone_setting.label_1cf1d4d0',
                ),
                value: layout.forwardPercent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    if (_isLandscape) {
      _restorePortrait();
    }
    _draft.dispose();
    super.dispose();
  }
}

class _MockVideoCard extends StatelessWidget {
  const _MockVideoCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 9,
          decoration: BoxDecoration(
            color: const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ],
    );
  }
}

class _PreviewSection extends StatelessWidget {
  const _PreviewSection({
    required this.color,
    required this.child,
  });

  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Center(
        child: child == null
            ? null
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
      ),
    );
  }
}

class _PreviewHandle extends StatelessWidget {
  const _PreviewHandle({required this.label, required this.line});
  final String label;
  final double line;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: line - 1.5,
        top: 0,
        bottom: 0,
        width: 3,
        child: const ColoredBox(color: Colors.white),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 12,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xDD1A1A1A),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x44FFFFFF)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _PercentChip extends StatelessWidget {
  const _PercentChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x221A73E8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          '$label $value%',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
    );
  }
}
