import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

sealed class CdnSelectResult {
  const CdnSelectResult();
}

final class CdnBuiltinResult extends CdnSelectResult {
  const CdnBuiltinResult(this.service);

  final CDNService service;
}

final class CdnCustomResult extends CdnSelectResult {
  const CdnCustomResult(this.host);

  final String host;
}

final class CdnClearCustomResult extends CdnSelectResult {
  const CdnClearCustomResult();
}

extension CdnSettings on Settings {
  static final _services = CDNService.values.asNameMap();
  CDNService get cdnService =>
      _services[stored(K.CDNService)] ?? CDNService.backupUrl;
  CDNService? get bangumiUpos => _services[stored(K.bangumiUpos)];
  String? get customCdnHost {
    final host = stored(K.customCDNUrl);
    return host == null || host.isEmpty ? null : host;
  }

  /// Legacy clients treat an empty override just like an absent one. Keep
  /// both replacements in a single Hive putAll so a failed write cannot leave
  /// a new builtin service paired with the old override.
  Future<void> chooseCdn(CdnSelectResult result) => switch (result) {
    CdnBuiltinResult(:final service) => writeAll([
      K.CDNService.to(service.name),
      if (customCdnHost != null) K.customCDNUrl.to(''),
    ]),
    CdnCustomResult(:final host) => write(K.customCDNUrl.to(host)),
    CdnClearCustomResult() => remove(K.customCDNUrl),
  };
}
