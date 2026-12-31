import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/brightness.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/drag_level.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';

class _Brightness extends ScreenBrightnessPlatform {
  double? window;
  double? systemValue;
  bool rejectSystem = false;

  @override
  Future<void> setApplicationScreenBrightness(double brightness) async {
    window = brightness;
  }

  @override
  Future<void> setSystemScreenBrightness(double brightness) async {
    if (rejectSystem) throw StateError('denied');
    systemValue = brightness;
  }
}

void main() {
  test('音量低段细调、高段加速，增强区连续且可逆', () {
    expect(dragVolume(0, 0.01), inExclusiveRange(0, 0.02));
    expect(dragVolume(0.8, 0.01), greaterThan(0.82));
    expect(dragVolume(0, 0.4), 1);
    expect(dragVolume(1, -0.4), 0);
    final boosted = dragVolume(1, 0.05);
    expect(boosted, inExclusiveRange(1, 2));
    expect(dragVolume(boosted, -0.05), closeTo(1, 1e-12));
    expect(
      dragVolume(dragVolume(0, 0.01), 0.01),
      closeTo(dragVolume(0, 0.02), 1e-12),
    );
  });

  test('Android 系统模式同时更新窗口，系统写入失败仍能调整', () async {
    final platform = _Brightness();
    await applyPlayerBrightness(platform, 0.3, android: true, system: true);
    expect(platform.window, 0.3);
    expect(platform.systemValue, 0.3);
    platform.rejectSystem = true;
    expect(
      await applyPlayerBrightness(platform, 0.7, android: true, system: true),
      isTrue,
    );
    expect(platform.window, 0.7);
  });

  test('Android 应用模式只写窗口，iOS 只写系统', () async {
    final platform = _Brightness();
    await applyPlayerBrightness(platform, 0.3, android: true, system: false);
    expect(platform.window, 0.3);
    expect(platform.systemValue, isNull);
    await applyPlayerBrightness(platform, 0.8, android: false, system: true);
    expect(platform.window, 0.3);
    expect(platform.systemValue, 0.8);
  });

  test('相同滑动距离在暗处比原来更细，在亮处比原来更快', () {
    const oldStep = 0.05 / 3;
    expect(dragBrightness(0.02, 0.05) - 0.02, inExclusiveRange(0, oldStep));
    expect(dragBrightness(0.8, 0.05) - 0.8, greaterThan(oldStep));
    expect(dragBrightness(0.8, -0.05), lessThan(0.8 - oldStep));
  });

  test('分段滑动与一次滑动一致，反向滑动可恢复', () {
    final value = dragBrightness(0.2, 0.1);
    expect(
      dragBrightness(value, 0.1),
      closeTo(dragBrightness(0.2, 0.2), 1e-12),
    );
    expect(dragBrightness(value, -0.1), closeTo(0.2, 1e-12));
  });

  test('可以从零调亮并限制在有效范围内', () {
    expect(dragBrightness(0, 0.01), greaterThan(0));
    expect(dragBrightness(0, 1), 1);
    expect(dragBrightness(1, -1), 0);
    expect(dragBrightness(0.5, 2), 1);
    expect(dragBrightness(0.5, -2), 0);
  });
}
