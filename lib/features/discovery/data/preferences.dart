import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/features/discovery/domain/rules.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/settings/settings.dart';

final discoveryPreferences = DiscoveryPreferences(prefs, people);

final class DiscoveryPreferences {
  DiscoveryPreferences(this._settings, this._people);
  final Settings _settings;
  final PeopleDirectory _people;
  VideoRules? _current;

  /// PeopleDirectory freezes each collection until its backing value changes.
  /// Compare the scalar settings and those identities once per batch, even
  /// after an import, reset or rollback which didn't run a settings callback.
  VideoRules get rules {
    final input = (
      titles: _settings.read(K.banWordForRecommend),
      creators: _settings.read(K.banWordForRecommendUpName),
      zones: _settings.read(K.banWordForZone),
      minDuration: _settings.read(K.minDurationForRcmd),
      minViews: _settings.read(K.minPlayForRcmd),
      minLikePercent: _settings.read(K.minLikeRatioForRecommend),
      exemptFollowed: _settings.read(K.exemptFilterForFollowed),
      playableOnly: _settings.read(K.removeBlockedRcmd),
      blocked: _people.blocked,
      allowed: _people.allowed,
      hidden: _people.hiddenRecommendations,
    );
    final previous = _current;
    if (previous != null && previous.input == input) return previous;
    return _current = VideoRules(input);
  }

  bool get filterPopular => _settings.read(K.applyFilterToHotVideos);
  bool get filterRank => _settings.read(K.applyFilterToRankVideos);
  bool get filterRelated => _settings.read(K.applyFilterToRelatedVideos);
  bool get filterSearch => _settings.read(K.applyFilterToSearch);
  bool get popularCanFilter => filterPopular || rules.filtersZones;

  List<T>? searchResults<T>(
    List<T>? rows,
    int? Function(T) mid,
    String Function(T) title,
  ) {
    if (rows == null || rows.isEmpty || !filterSearch) return rows;
    final filter = rules;
    return [
      for (final row in rows)
        if (filter.acceptsSearch(mid(row), title(row))) row,
    ];
  }

  Future<bool> appendLiteral(TextKey key, String text) async {
    final literal = RegExp.escape(text.trim());
    if (literal.isEmpty) return false;
    final entries = KeywordPatterns.parse(_settings.read(key));
    if (entries.contains(literal)) return false;
    entries.add(literal);
    await _settings.write(key.to(entries.join('\n')));
    return true;
  }
}
