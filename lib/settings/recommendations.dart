import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension RecommendationSettings on Settings {
  List<RcmdSource> get rcmdSources {
    final savedSources = stored(K.rcmdSources);
    if (savedSources != null) {
      final sources = <RcmdSource>[];
      for (final name in savedSources) {
        final source = RcmdSource.values
            .where((e) => e.name == name)
            .firstOrNull;
        if (source != null && !sources.contains(source)) sources.add(source);
      }
      if (sources.isNotEmpty) return sources;
    }
    // 本地旧模式的 2 是 App+Web，上游旧来源的 2 是 PC。
    switch (stored(K.rcmdMode)) {
      case 0:
        return [RcmdSource.app];
      case 1:
        return [RcmdSource.web];
      case 2:
        return [RcmdSource.app, RcmdSource.web];
    }
    final legacy = stored(K.rcmdSource);
    if (legacy != null && legacy >= 0 && legacy < RcmdSource.values.length) {
      return [RcmdSource.values[legacy]];
    }
    if (stored(K.appRcmd) case final bool legacyApp) {
      return [legacyApp ? RcmdSource.app : RcmdSource.web];
    }
    return [RcmdSource.app, RcmdSource.web, RcmdSource.desktop];
  }

  Future<void> setRcmdSources(List<RcmdSource> sources) async {
    if (sources.isEmpty) return;
    await write(
      K.rcmdSources.to(sources.map((e) => e.name).toSet().toList()),
    );
  }

  int get rcmdLoadLimit {
    final value = stored(K.rcmdLoadLimit);
    return value is int && value > 0 ? value : 0;
  }

  Future<void> setRcmdLoadLimit(int value) =>
      write(K.rcmdLoadLimit.to(value > 0 ? value : 0));
}
