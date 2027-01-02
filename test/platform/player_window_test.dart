import 'package:flutter_test/flutter_test.dart';
import 'package:nativeapi/nativeapi.dart' as n;

import 'package:pilinarafuture/platform/desktop/player_window.dart';

const _normal = n.Rectangle(x: 34, y: 56, width: 1200, height: 800);
const _minimum = n.Size(width: 480, height: 240);

class _Window extends Fake implements n.Window {
  @override
  bool isFullScreen = false;
  @override
  bool isAlwaysOnTop = false;
  @override
  n.TitleBarStyle titleBarStyle = .normal;
  @override
  double aspectRatio = 1.5;
  @override
  n.Size minimumSize = _minimum;
  n.Rectangle _bounds = _normal;
  @override
  n.Rectangle get bounds => _bounds;
  @override
  set bounds(n.Rectangle value) {
    onBounds?.call();
    _bounds = value;
  }

  void Function()? onBounds;
  @override
  set contentSize(n.Size value) {
    bounds = n.Rectangle(
      x: bounds.x,
      y: bounds.y,
      width: value.width,
      height: value.height,
    );
  }
}

void main() {
  late _Window native;
  late PlayerWindow player;
  final owner = Object(), other = Object();
  void enter({
    Object? asOwner,
    (int, int) video = (16, 9),
    (int?, int?) source = (null, null),
    bool hideTitleBar = true,
  }) => player.enter(
    asOwner ?? owner,
    decoded: video,
    source: source,
    hideTitleBar: hideTitleBar,
  );
  void normal({bool pinned = false}) {
    expect(native.bounds, _normal);
    expect(native.minimumSize, _minimum);
    expect(native.aspectRatio, 1.5);
    expect(native.titleBarStyle, n.TitleBarStyle.normal);
    expect(native.isAlwaysOnTop, pinned);
    expect(player.pinned.peek(), pinned);
    expect(player.inPip(owner), isFalse);
    expect(player.changingGeometry, isFalse);
  }

  setUp(() {
    native = _Window();
    player = PlayerWindow(() => native);
  });

  test('manual pin survives return, final release restores the original native state', () {
    player.pin(owner, true);
    var resized = 0;
    native.onBounds = () {
      expect(player.changingGeometry, isTrue);
      if (resized++ > 0) expect(native.aspectRatio, 0);
    };
    enter();
    expect(native.titleBarStyle, n.TitleBarStyle.hidden);
    expect(native.bounds.height, 280);
    expect(native.bounds.width, closeTo(280 * 16 / 9, 1e-8));
    expect(native.minimumSize.height, 160);
    expect(native.aspectRatio, 16 / 9);
    expect(player.inPip(owner), isTrue);
    player.pin(owner, false);
    expect(native.isAlwaysOnTop, isTrue);
    player
      ..exit(owner)
      ..exit(owner);
    expect(resized, 2);
    normal(pinned: true);
    player.release(owner);
    normal();
  });

  test('only the current owner can release or change the window', () {
    player.exit(owner);
    normal();
    enter();
    enter(video: (9, 16));
    player.exit(other);
    expect(native.aspectRatio, 16 / 9);
    player.release(owner);
    normal();
    enter(asOwner: other, video: (9, 16));
    player
      ..release(owner)
      ..exit(owner);
    expect(native.aspectRatio, 9 / 16);
    expect(player.inPip(other), isTrue);
    player.release(other);
    normal();
  });

  test('capture final user bounds, keep position and rotate the long side', () {
    enter();
    native.bounds = const n.Rectangle(x: -80, y: 8, width: 900, height: 506);
    player.exit(owner);
    enter(video: (9, 16));
    expect(
      native.bounds,
      const n.Rectangle(x: -80, y: 8, width: 450, height: 800),
    );
    expect(native.minimumSize.width, 160);
    native.bounds = const n.Rectangle(x: 51, y: 33, width: 360, height: 640);
    player.exit(owner);
    enter(video: (16, 9));
    expect(
      native.bounds,
      const n.Rectangle(x: 51, y: 33, width: 640, height: 360),
    );
    player.exit(owner);
    enter(video: (4, 3));
    expect(
      native.bounds,
      const n.Rectangle(x: 51, y: 33, width: 640, height: 480),
    );
    player.release(owner);
    normal();
  });

  test('ignore partial dimensions and full-screen attempts, preserve an external pin', () {
    native
      ..isFullScreen = true
      ..isAlwaysOnTop = true;
    enter(asOwner: other);
    normal(pinned: true);
    native.isFullScreen = false;
    enter(video: (1920, 0), source: (1080, 1920), hideTitleBar: false);
    expect(native.aspectRatio, 9 / 16);
    expect(native.titleBarStyle, n.TitleBarStyle.normal);
    player.exit(owner);
    enter(video: (0, -1), source: (null, 0));
    expect(native.aspectRatio, 16 / 9);
    player.detach();
    normal(pinned: true);
  });

  test('a failed resize rolls back without stranding a claim', () {
    native.onBounds = () {
      native.onBounds = null;
      throw StateError('failed resize');
    };
    expect(enter, throwsStateError);
    normal();
    enter(asOwner: other);
    expect(player.inPip(other), isTrue);
    player.detach();
    normal();
  });

  test('detached windows are ignored until the host is ready', () {
    n.Window? current;
    player = PlayerWindow(() => current);
    enter();
    player.pin(owner, true);
    normal();
    current = native;
    enter(asOwner: other);
    expect(player.inPip(other), isTrue);
    player.detach();
    normal();
  });
}
