import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/features/dynamics/domain/visibility.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

/// A settings write has one destination. Recompile only when the stored text
/// changes, including after an import or reset outside the settings screen.
final class DynamicPreferences {
  String? _source;
  List<RegExp> _patterns = const [];

  DynamicVisibility snapshot({
    bool authorChannel = false,
    Set<int>? temporary,
  }) {
    final source = Pref.banWordForDyn;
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
      removeUnavailable: Pref.removeBlockedDyn,
      removePaidVideos: Pref.removeOnlyFansVideoDyn,
      removeGoods: Pref.antiGoodsDyn,
      removeDynamicVideos: Pref.removeDynVideoDyn,
    );
  }
}

final dynamicPreferences = DynamicPreferences();
