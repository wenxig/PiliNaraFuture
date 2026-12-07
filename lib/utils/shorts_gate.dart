import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/utils/extension/dimension_ext.dart';
import 'package:pilinarafuture/utils/storage.dart';

/// Shorts 模式的竖屏闸门 —— **只认白名单**。
///
/// 这是「不会刷到横屏」的保证：任何一条视频，只要不能**明确证明**是竖屏
/// （height > width），一律不放进 Shorts 流。未知、接口失败、尺寸缺失、
/// 明确横屏全部丢弃，宁可列表短一点也不放一条横屏进来。
abstract final class ShortsGate {
  /// 「竖屏视频自动进入 Shorts」开关，改完即时生效，不用重启。
  ///
  /// **预设 = false**：保留以前的模式，竖屏视频照常打开普通详情页。
  /// 只有用户在「Shorts 设置」里主动开启，才会自动切到 Shorts。
  /// 用户手动改过的值优先，不会被出厂设置覆盖。
  static bool get autoEnabled =>
      (GStorage.setting.get('autoShortsMode') as bool?) ?? false;

  static void setAutoEnabled(bool v) {
    GStorage.setting.put('autoShortsMode', v);
  }

  /// 明确竖屏：高度 > 宽度。缺任一尺寸都返回 false。
  /// rotate=1 时 B 站会把 w/h 对调，这里保持一致。
  static bool isVerticalSize(int? w, int? h, {int rotate = 0}) {
    if (w == null || h == null || w <= 0 || h <= 0) return false;
    return rotate == 1 ? w > h : h > w;
  }

  /// 视频详情里的 dimension 已经是服务端权威尺寸。
  static bool isVerticalDetail(VideoDetailData d) =>
      d.dimension?.isVertical == true;

  /// 推荐卡片 uri 里的 player_width / player_height 快速判定（可能为 false）。
  static bool quickFromUri(String? uri) => uri?.isVerticalFromUri ?? false;

  /// **强制确认**：向 /x/web-interface/wbi/view 要一次权威 dimension。
  /// 只有明确竖屏才返回 true；接口报错 / 无 dimension / 横屏全为 false。
  static Future<bool> confirm(String bvid) async {
    if (bvid.isEmpty) return false;
    try {
      final res = await VideoHttp.videoIntro(bvid: bvid);
      return switch (res) {
        Success(:final response) => isVerticalDetail(response),
        _ => false,
      };
    } catch (_) {
      return false;
    }
  }

  /// 运行时二次闸：播放器给出真实显示尺寸后才调用。
  /// dw/dh 是 libmpv 的 display dimensions（已考虑旋转）。
  /// 留 15% 余量避免把 9:16 误判成横屏；16:9 一定会被拦下。
  static bool isLandscapeRuntime(int? w, int? h) {
    if (w == null || h == null || w <= 0 || h <= 0) return false;
    return w > h * 1.15;
  }
}
