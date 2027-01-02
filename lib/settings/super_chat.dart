import 'package:pilinarafuture/settings/layout_defaults.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef SuperChatStyle = ({
  bool enabled,
  double width,
  double scale,
  double opacity,
});

abstract final class SuperChatPreferences {
  static const minWidth = 25.0;
  static const keys = <PreferenceKey<Object>>[
    K.enableFullScreenSC,
    K.fullScreenSCWidth,
    K.fullScreenSCScale,
    K.fullScreenSCOpacity,
  ];
  static SuperChatStyle read(Settings settings) {
    final width = settings.stored(K.fullScreenSCWidth)?.toDouble();
    double readRatio(DoubleKey key) {
      final value = settings.read(key);
      return key.valid(value) ? value : key.initial;
    }

    return (
      enabled: settings.read(K.enableFullScreenSC),
      width: width != null && width.isFinite && width >= minWidth
          ? width
          : defaultSuperChatWidth,
      scale: readRatio(K.fullScreenSCScale),
      opacity: readRatio(K.fullScreenSCOpacity),
    );
  }
}
