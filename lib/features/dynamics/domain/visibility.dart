import 'package:pilinarafuture/models/dynamics/result.dart';

/// Rules for a single fetch. Channels for one author bypass feed-only filters.
/// An explicit dynamics block precedes the general whitelist, as on the feed.
final class DynamicVisibility {
  const DynamicVisibility({
    this.authorChannel = false,
    this.blocked = const {},
    this.temporary = const {},
    this.allowed = const {},
    this.patterns = const [],
    this.removeUnavailable = false,
    this.removePaidVideos = false,
    this.removeGoods = false,
    this.removeDynamicVideos = false,
  });

  final bool authorChannel;
  final Set<int> blocked;
  final Set<int> temporary;
  final Set<int> allowed;
  final List<RegExp> patterns;
  final bool removeUnavailable;
  final bool removePaidVideos;
  final bool removeGoods;
  final bool removeDynamicVideos;

  bool allows(DynamicItemModel item) {
    final mid = item.modules.moduleAuthor?.mid;
    if (!authorChannel && blocked.contains(mid)) return false;
    if (allowed.contains(mid)) return true;
    if (!authorChannel && temporary.contains(mid)) return false;
    if (!authorChannel && removeDynamicVideos && item.hasDynVideoBadge) {
      return false;
    }
    return !_hidden(item) && (item.orig == null || !_hidden(item.orig!));
  }

  bool _hidden(DynamicItemModel item) {
    if (removeUnavailable && item.hasNoPrivilegeDynamic) return true;
    if (removePaidVideos && item.hasOnlyFansVideoBadge) return true;
    final module = item.modules.moduleDynamic;
    if (removeGoods && module?.additional?.type == 'ADDITIONAL_TYPE_GOODS') {
      return true;
    }
    if (patterns.isEmpty) return false;
    final major = module?.major;
    final opus = major?.opus;
    final title = switch (major?.type) {
      'MAJOR_TYPE_ARCHIVE' => major?.archive?.title,
      'MAJOR_TYPE_UGC_SEASON' => major?.ugcSeason?.title,
      'MAJOR_TYPE_PGC' => major?.pgc?.title,
      'MAJOR_TYPE_COURSES' => major?.courses?.title,
      _ => null,
    };
    final text =
        (opus?.title ?? '') +
        (opus?.summary?.text ?? '') +
        (module?.desc?.text ?? '') +
        (title ?? '');
    return patterns.any((rule) => rule.hasMatch(text));
  }
}
