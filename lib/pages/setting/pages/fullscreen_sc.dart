import 'package:pilinarafuture/settings/layout_defaults.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:math' as math;

import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/extra_hittest_stack.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/pages/live_room/superchat/preview.dart';
import 'package:pilinarafuture/pages/live_room/superchat/superchat_card.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/fullscreen.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart';

class FullScreenSc extends StatefulWidget {
  const FullScreenSc({super.key});

  @override
  State<FullScreenSc> createState() => _FullScreenScState();
}

class _FullScreenScState extends State<FullScreenSc> {
  var _width = Pref.fullScreenSCWidth;
  var _enable = Pref.enableFullScreenSC;
  var _opacity = Pref.fullScreenSCOpacity;
  var _scale = Pref.fullScreenSCScale;

  final _randomSC = previewSuperChat();
  late ColorScheme _colorScheme;

  @override
  void initState() {
    super.initState();
    if (PlatformUtils.isAndroid) {
      landscapeLeftMode();
    } else if (PlatformUtils.isIOS) {
      landscapeRightMode();
    }
  }

  @override
  void dispose() {
    if (PlatformUtils.isMobile) {
      if (Pref.horizontalScreen) {
        fullMode();
      } else {
        portraitUpMode();
      }
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _colorScheme = ColorScheme.of(context);
  }

  void _onReset() {
    _scale = 1.0;
    _opacity = 1.0;
    _enable = true;
    _width = defaultSuperChatWidth;
    prefs.resetAll({
      K.enableFullScreenSC,
      K.fullScreenSCWidth,
      K.fullScreenSCOpacity,
      K.fullScreenSCScale,
    });
    setState(() {});
  }

  void _onEnableChanged([_]) {
    _enable = !_enable;
    setState(() {});
    prefs.write(K.enableFullScreenSC.to(_enable));
  }

  void _onOpacityChanged(double value) {
    _opacity = value.toPrecision(2);
    setState(() {});
  }

  void _onOpacityChangeEnd(double value) {
    prefs.write(K.fullScreenSCOpacity.to(_opacity));
  }

  void _onScaleChanged(double value) {
    _scale = value.toPrecision(2);
    setState(() {});
  }

  void _onScaleChangeEnd(double value) {
    prefs.write(K.fullScreenSCScale.to(_scale));
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(tr('pages.setting.pages.fullscreen_sc.text_69db2199')),
            Transform.scale(
              scale: 0.8,
              alignment: .centerRight,
              child: Switch(value: _enable, onChanged: _onEnableChanged),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _onReset,
            child: Text(tr('pages.setting.pages.fullscreen_sc.text_cb5d682b')),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 10,
            thumbSize: const WidgetStatePropertyAll(Size(4, 25)),
          ),
          child: Stack(
            children: [
              if (_enable)
                Padding(
                  padding: const .only(right: 17, left: 25, bottom: 25),
                  child: Opacity(
                    opacity: _opacity,
                    child: Transform.scale(
                      scale: _scale,
                      alignment: .bottomLeft,
                      child: LayoutBuilder(
                        builder: (_, constraints) =>
                            _buildSC(constraints.maxWidth),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 0,
                right: 0,
                left: 0,
                child: Align(
                  alignment: .topRight,
                  child: Container(
                    padding: const .symmetric(horizontal: 16),
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisSize: .min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                tr(
                                  'pages.setting.pages.fullscreen_sc.text_71e764dd',
                                  [_opacity.toStringAsFixed(2)],
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 7,
                              child: SettingsSlider(
                                min: 0.1,
                                max: 1.0,
                                padding: .zero,
                                value: _opacity,
                                onPreview: _onOpacityChanged,
                                onCommit: _onOpacityChangeEnd,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                tr(
                                  'pages.setting.pages.fullscreen_sc.text_d791e486',
                                  [_scale.toStringAsFixed(2)],
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 7,
                              child: SettingsSlider(
                                min: 0.1,
                                max: 1.0,
                                padding: .zero,
                                value: _scale,
                                onPreview: _onScaleChanged,
                                onCommit: _onScaleChangeEnd,
                              ),
                            ),
                          ],
                        ),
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

  double? _beforeDrag;
  Widget _buildSC(double limit) {
    return Align(
      alignment: .bottomLeft,
      child: ExtraHitTestStack(
        clipBehavior: .none,
        children: [
          SizedBox(
            width: math.min(limit, _width),
            child: IgnorePointer(
              child: SuperChatCard(item: _randomSC, persistentSC: true),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            right: -17,
            width: 34,
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeRight,
              child: Listener(
                onPointerCancel: (_) => _cancelWidth(),
                child: GestureDetector(
                  behavior: .opaque,
                  onHorizontalDragStart: (_) => _beforeDrag = _width,
                  onHorizontalDragCancel: _cancelWidth,
                  onHorizontalDragUpdate: (details) =>
                      _onHorizontalDragUpdate(details, limit),
                  onHorizontalDragEnd: _onHorizontalDragEnd,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: .circle,
                      color: _colorScheme.secondaryContainer.withValues(
                        alpha: .8,
                      ),
                    ),
                    child: Icon(
                      size: 18,
                      CustomIcons.open_in_full_rotate_45,
                      color: _colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _cancelWidth() {
    if (_beforeDrag == null) return;
    setState(() => _width = _beforeDrag!);
    _beforeDrag = null;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, double limit) {
    _width = (math.min(_width, limit) + details.delta.dx).clamp(
      math.min(25.0, limit),
      limit,
    );
    setState(() {});
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_beforeDrag == null) return;
    _beforeDrag = null;
    prefs.write(K.fullScreenSCWidth.to(_width));
  }
}
