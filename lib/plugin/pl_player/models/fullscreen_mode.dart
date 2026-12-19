import 'package:pilinarafuture/i18n/strings.dart';

const double kScreenRatio = 1.2;

// 全屏模式
enum FullScreenMode {
  // 根据内容自适应
  auto('player.fullscreenMode.auto'),
  // 不改变当前方向
  none('player.fullscreenMode.none'),
  // 始终竖屏
  vertical('player.fullscreenMode.vertical'),
  // 始终横屏
  horizontal('player.fullscreenMode.horizontal'),
  // 屏幕长宽比 < kScreenRatio 或为竖屏视频时竖屏，否则横屏
  ratio('player.fullscreenMode.ratio'),
  // 强制重力转屏（仅安卓）
  gravity('player.fullscreenMode.gravity');

  String get desc => tr(_descKey, this == ratio ? [kScreenRatio] : const []);
  final String _descKey;
  const FullScreenMode(this._descKey);
}
