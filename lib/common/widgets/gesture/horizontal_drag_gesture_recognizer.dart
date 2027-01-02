import 'package:flutter/gestures.dart'
    show
        Offset,
        GestureRecognizer,
        PointerDownEvent,
        HorizontalDragGestureRecognizer,
        DeviceGestureSettings,
        PointerDeviceKind,
        kPrecisePointerHitSlop,
        PointerPanZoomStartEvent;

import 'package:pilinarafuture/settings/display.dart';
import 'package:pilinarafuture/settings/settings.dart';

mixin InitialPositionMixin on GestureRecognizer {
  Offset? _initialPosition;
  Offset? get initialPosition => _initialPosition;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _initialPosition = event.position;
    super.addAllowedPointer(event);
  }

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    _initialPosition = event.position;
    super.addAllowedPointerPanZoom(event);
  }
}

class CustomHorizontalDragGestureRecognizer
    extends HorizontalDragGestureRecognizer
    with InitialPositionMixin {
  CustomHorizontalDragGestureRecognizer({
    super.debugOwner,
    super.supportedDevices,
    super.allowedButtonsFilter,
    double? touchSlop,
  }) : _gestureSettings = DeviceGestureSettings(
         touchSlop: touchSlop ?? prefs.touchSlopH,
       );

  @override
  DeviceGestureSettings get gestureSettings => _gestureSettings;
  final DeviceGestureSettings _gestureSettings;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    return _computeHitSlop(
      globalDistanceMoved.abs(),
      gestureSettings,
      pointerDeviceKind,
      _initialPosition,
      lastPosition.global,
    );
  }

  @override
  Type get runtimeType => HorizontalDragGestureRecognizer;
}

bool _computeHitSlop(
  double globalDistanceMoved,
  DeviceGestureSettings settings,
  PointerDeviceKind kind,
  Offset? initialPosition,
  Offset lastPosition,
) {
  switch (kind) {
    case .mouse:
      return globalDistanceMoved > kPrecisePointerHitSlop;
    case .stylus:
    case .invertedStylus:
    case .unknown:
    case .touch:
      return globalDistanceMoved > settings.touchSlop! &&
          _calcAngle(initialPosition!, lastPosition);
    case .trackpad:
      return globalDistanceMoved > settings.touchSlop! &&
          _calcAngle(initialPosition!, lastPosition);
  }
}

bool _calcAngle(Offset initialPosition, Offset lastPosition) {
  final offset = lastPosition - initialPosition;
  return offset.dx.abs() > offset.dy.abs() * 3;
}
