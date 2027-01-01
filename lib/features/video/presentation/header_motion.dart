import 'package:flutter/foundation.dart' show clampDouble;
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// The player header is owned by a page, even when two pages temporarily
/// share the same playback session during a mini-player handoff.
final class VideoHeaderMotion extends ChangeNotifier {
  VideoHeaderMotion({
    required TickerProvider vsync,
    required this.onExpanded,
    required this.toolbar,
  }) : _height = AnimationController.unbounded(vsync: vsync) {
    _height.addListener(notifyListeners);
  }

  /// Playback state also changes the pinned height without starting a spring.
  void playbackChanged() => notifyListeners();
  final VoidCallback onExpanded;
  final double toolbar;
  final AnimationController _height;
  double _normal = 0;
  double _tall = 0;
  bool _vertical = false;
  bool _reduced = false;
  bool _pinned = false;
  int _revision = 0;

  bool get pinned => _pinned;
  double get minimum => _normal;
  double get _target => _vertical ? _tall : _normal;
  double get extent =>
      _pinned ? clampDouble(_height.value, toolbar, _tall) : _target;

  void layout({
    required double normal,
    required double tall,
    required bool reduced,
    required bool vertical,
  }) {
    if (normal != _normal ||
        tall != _tall ||
        reduced != _reduced ||
        vertical != _vertical) {
      _reset();
      _normal = normal < toolbar ? toolbar : normal;
      _tall = tall < _normal ? _normal : tall;
      _reduced = reduced;
      _vertical = vertical;
    }
  }

  /// A null offset means there is no scrollable portrait viewport attached.
  /// While moving, the currently painted extent and velocity are authoritative.
  void reveal({required bool vertical, required double? offset}) {
    final from = _pinned
        ? extent
        : clampDouble(
            _target - (offset ?? 0),
            toolbar,
            _tall < toolbar ? toolbar : _tall,
          );
    final velocity = _height.velocity;
    _vertical = vertical;
    final to = _target;
    _reset();
    if (offset == null || _normal == 0) return;
    if (_reduced || (to - from).abs() < 0.01) {
      if (to >= from) onExpanded();
      notifyListeners();
      return;
    }
    final revision = _revision;
    _pinned = true;
    _height.value = from;
    final spring = SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: 870),
      from,
      to,
      velocity,
      snapToEnd: true,
      tolerance: const Tolerance(distance: 0.1, velocity: 1),
    );
    _height.animateWith(spring).whenCompleteOrCancel(() {
      if (_revision != revision) return;
      // Keep the header pinned through the last layout so the scroll position
      // is corrected before handing the extent back to the sliver.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_revision != revision) return;
        _pinned = false;
        if (to > from) onExpanded();
        notifyListeners();
      });
    });
  }

  void _reset() {
    _revision++;
    _height.stop();
    _pinned = false;
  }

  @override
  void dispose() {
    _reset();
    _height.dispose();
    super.dispose();
  }
}
