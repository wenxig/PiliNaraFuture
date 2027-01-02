import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/features/dynamics/domain/visibility.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// A settings write has one destination. Recompile only when the stored text
/// changes, including after an import or reset outside the settings screen.
final class DynamicPreferences {
  String? _source;
  List<RegExp> _patterns = const [];

  DynamicVisibility snapshot({
    bool authorChannel = false,
    Set<int>? temporary,
  }) {
    final source = prefs.read(K.banWordForDyn);
    if (_source != source) {
      _patterns = KeywordPatterns.compile(source);
      _source = source;
    }
    return DynamicVisibility(
      authorChannel: authorChannel,
      blocked: people.hiddenDynamics,
      temporary: temporary == null ? const {} : Set.unmodifiable(temporary),
      allowed: people.allowed.keys.toSet(),
      patterns: _patterns,
      removeUnavailable: prefs.read(K.removeBlockedDyn),
      removePaidVideos: prefs.read(K.removeOnlyFansVideoDyn),
      removeGoods: prefs.read(K.antiGoodsDyn),
      removeDynamicVideos: prefs.read(K.removeDynVideoDyn),
    );
  }
}

final dynamicPreferences = DynamicPreferences();
