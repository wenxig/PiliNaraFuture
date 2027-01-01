import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/features/player/application/clock.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/runtime/throttle.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

class _BatteryInfo {
  const _BatteryInfo({required this.level, required this.state});

  final int level;
  final BatteryState state;

  IconData? get icon => switch (state) {
    BatteryState.charging => Icons.battery_charging_full,
    BatteryState.connectedNotCharging => Icons.power,
    BatteryState.full => Icons.battery_full,
    _ => null,
  };
}

mixin TimeBatteryMixin<T extends StatefulWidget> on State<T> {
  PlPlayerController get plPlayerController;
  late final titleKey = GlobalKey();
  bool get isPortrait;
  bool get isFullScreen;
  bool get horizontalScreen;

  late final _clock = PlayerClock((time) => _now.value = _format.format(time));
  bool _enabled = false;
  EffectCleanup? _layoutSubscription;
  EffectCleanup? _fullscreenSubscription;
  final _now = signal('');

  static final _format = DateFormat('HH:mm');

  @override
  void initState() {
    super.initState();
    _layoutSubscription = plPlayerController.fullscreenLayout.listenChanges((
      _,
    ) {
      if (mounted) {
        setState(() {});
        _refreshLayout();
      }
    });
    _fullscreenSubscription = plPlayerController.isFullScreen.listenChanges((
      _,
    ) {
      if (mounted) _refreshLayout();
    });
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshLayout();
  }

  void onFullscreenLayoutChanged() {}

  void _refreshLayout() {
    _refreshStatus();
    onFullscreenLayoutChanged();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = TickerMode.valuesOf(context).enabled;
    _refreshStatus();
  }

  void _refreshStatus() {
    if (_enabled && _showClock) {
      _clock.start();
    } else {
      _clock.stop();
    }
    if (_enabled && _showCurrTime && _showBatteryLevel) {
      _startBatteryInfoListener();
    } else {
      _stopBatteryInfoListener();
    }
  }

  @override
  void dispose() {
    _layoutSubscription?.call();
    _fullscreenSubscription?.call();
    _stopBatteryInfoListener();
    _clock.stop();
    super.dispose();
  }

  bool get _showCurrTime => !isPortrait && (isFullScreen || !horizontalScreen);
  bool get _showClock =>
      _showCurrTime &&
      (!plPlayerController.usesFullscreenLayout ||
          plPlayerController.fullscreenLayout.value.shows(
            PlayerLayoutControl.clock,
          ));
  late final _battery = Battery();
  late final Signal<_BatteryInfo?> _batteryInfo = Signal<_BatteryInfo?>(null);
  StreamSubscription<BatteryState>? _batterySubscription;
  bool get _showBatteryLevel => plPlayerController.usesFullscreenLayout
      ? plPlayerController.fullscreenLayout.value.shows(
          PlayerLayoutControl.battery,
        )
      : prefs.read(K.showBatteryLevel);

  final _batteryRead = Throttle(const Duration(seconds: 30));
  int _readRevision = 0;
  Future<void> _updateBatteryInfo([BatteryState? state]) async {
    if (state == null && !_batteryRead.tryAcquire()) return;
    final revision = ++_readRevision;
    try {
      final batteryState = state ?? await _battery.batteryState;
      if (revision != _readRevision) return;
      final batteryLevel = await _battery.batteryLevel;
      if (mounted &&
          revision == _readRevision &&
          _showCurrTime &&
          _showBatteryLevel) {
        _batteryInfo.value = _BatteryInfo(
          level: batteryLevel,
          state: batteryState,
        );
      }
    } catch (_) {}
  }

  void _startBatteryInfoListener() {
    _batterySubscription ??= _battery.onBatteryStateChanged.listen((state) {
      if (mounted && _enabled) _updateBatteryInfo(state);
    }, onError: (_) {});
    _updateBatteryInfo();
  }

  void _stopBatteryInfoListener() {
    _readRevision++;
    _batteryRead.reset();
    _batterySubscription?.cancel();
    _batterySubscription = null;
  }

  Widget _batteryStatusIcon(_BatteryInfo batteryInfo) {
    final icon = batteryInfo.icon;
    if (icon == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Icon(icon, color: Colors.white, size: 13),
    );
  }

  List<Widget>? get timeBatteryWidgets {
    if (_showCurrTime) {
      return [
        if (_showBatteryLevel) ...[
          SignalBuilder(
            builder: (_) {
              final batteryInfo = _batteryInfo.value;
              if (batteryInfo == null) {
                return const SizedBox.shrink();
              }
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _batteryStatusIcon(batteryInfo),
                  Text(
                    '${batteryInfo.level}%',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              );
            },
          ),
          if (_showClock) const SizedBox(width: 10),
        ],
        if (_showClock)
          SignalBuilder(
            builder: (_) => Text(
              _now.value,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
      ];
    }
    return null;
  }
}
