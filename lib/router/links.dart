import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/models/video_reply_preview.dart';

/// Externally supplied URLs are parsed once, then dispatched by the app.
/// Navigation clients do not import concrete pages or platform listeners.
abstract class LinkNavigation {
  const LinkNavigation();

  static final _prefix = RegExp(r'^\S+://');

  bool get preferExternal;
  Future<void> launch(String url);
  void web(String url, {bool off = false});
  Future<bool> routeUri(
    Uri uri, {
    bool selfHandle = false,
    bool off = false,
    Map<String, String>? parameters,
    int? businessId,
    int? oid,
  });
  Future<void> video(
    int? aid,
    String? bvid, {
    bool showDialog = true,
    bool off = false,
    int? progress,
    String? part,
    VideoReplyPreview? preview,
    Int64? rootRpId,
    Int64? secondRpId,
  });

  Future<bool> routeUrl(
    String url, {
    bool selfHandle = false,
    bool off = false,
    Map<String, String>? parameters,
    int? businessId,
    int? oid,
  }) async {
    if (url.isEmpty) return false;
    final normalized = url.startsWith('//')
        ? 'https:$url'
        : _prefix.hasMatch(url)
        ? url
        : 'https://$url';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return false;
    return routeUri(
      uri,
      selfHandle: selfHandle,
      off: off,
      parameters: parameters,
      businessId: businessId,
      oid: oid,
    );
  }

  Future<void> open(
    String url, {
    bool inApp = false,
    Map<String, String>? parameters,
  }) async {
    final external = !inApp && preferExternal;
    final handled = await routeUrl(
      url,
      selfHandle: external,
      parameters: parameters,
    );
    if (!handled && external) await launch(url);
  }
}

bool matchesHost(String host, String domain) =>
    host == domain || host.endsWith('.$domain');

/// Explicit playback positions take precedence. Show a short lead-in for
/// danmaku jumps, while ordinary timestamps use seconds, including fractions.
int? linkVideoProgress(Map<String, String> params) {
  if (params['start_progress'] case final value?) return int.tryParse(value);
  if (params['dm_progress'] case final value?) {
    final ms = int.tryParse(value);
    return ms == null
        ? null
        : ms > 3000
        ? ms - 3000
        : 0;
  }
  final seconds = double.tryParse(params['t'] ?? '');
  if (seconds == null) return null;
  final ms = seconds * 1000;
  return ms.isFinite ? ms.toInt() : null;
}
