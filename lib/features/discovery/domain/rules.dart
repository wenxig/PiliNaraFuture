import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/models/model_video.dart';

/// A single response is evaluated against a single immutable snapshot. The
/// per-surface switches are deliberately separate from these common rules.
typedef VideoFilterInput = ({
  String titles,
  String creators,
  String zones,
  int minDuration,
  int minViews,
  int minLikePercent,
  bool exemptFollowed,
  bool playableOnly,
  Set<int> blocked,
  Map<int, String> allowed,
  Map<int, String> hidden,
});

final class VideoRules {
  VideoRules(this.input)
    : _titles = KeywordPatterns.compile(input.titles),
      _creators = KeywordPatterns.compile(input.creators),
      _zones = KeywordPatterns.compile(input.zones);

  final VideoFilterInput input;
  final List<RegExp> _titles, _creators, _zones;

  bool get filtersZones => _zones.isNotEmpty;

  bool acceptsOwner(int? id) =>
      !input.blocked.contains(id) || input.allowed.containsKey(id);
  bool acceptsTitle(String title) => !_titles.hasMatch(title);

  /// App recommendation cards carry a zone and a playability flag. The
  /// original web feed only has the global visibility check at this stage.
  bool acceptsApp(int? mid, {required String? zone, required int? playable}) =>
      input.allowed.containsKey(mid) ||
      ((!input.playableOnly || playable == 1) &&
          !input.blocked.contains(mid) &&
          (zone == null || !_zones.hasMatch(zone)));

  /// Zone rules always apply to popular and rank lists. The opt-in controls
  /// the global block list and the video criteria below.
  bool acceptsCategory(int? mid, String? zone, {required bool full}) =>
      input.allowed.containsKey(mid) ||
      ((!full || !input.blocked.contains(mid)) &&
          (zone == null || !_zones.hasMatch(zone)));

  bool acceptsVideo(BaseVideoItemModel video, {bool recommendation = false}) {
    if (recommendation && input.exemptFollowed && video.isFollowed) return true;
    final mid = video.owner.mid;
    if (input.hidden.containsKey(mid)) return false;
    if (input.allowed.containsKey(mid)) return true;

    if (video.duration > 0 && video.duration < input.minDuration) return false;
    final views = video.stat.view;
    if (views != null && views >= 0) {
      if (views < input.minViews) return false;
      final likes = video.stat.like;
      if (likes != null &&
          likes >= 0 &&
          likes * 100 < input.minLikePercent * views) {
        return false;
      }
    }
    final name = video.owner.name;
    return acceptsTitle(video.title) &&
        (name == null || !_creators.hasMatch(name));
  }

  /// Search historically shares only hidden creators, allowlists and titles.
  bool acceptsSearch(int? mid, String title) =>
      !input.hidden.containsKey(mid) &&
      (input.allowed.containsKey(mid) || acceptsTitle(title));
}
