import 'package:pilinarafuture/features/discovery/domain/pages.dart';
import 'package:pilinarafuture/features/discovery/domain/rules.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

/// Decode each wire format in one pass. Cheap gates precede model creation.
/// A raw empty page is terminal. A page hidden entirely by local rules isn't.
final class FeedDecoder {
  const FeedDecoder(this.rules);
  final VideoRules rules;

  List<RcmdVideoItemModel> web(List<dynamic> cards) {
    final result = <RcmdVideoItemModel>[];
    for (final card in cards) {
      if (card is! Map<String, dynamic> ||
          card['goto'] != 'av' ||
          !rules.acceptsOwner(safeToInt(card['owner']?['mid']))) {
        continue;
      }
      final item = RcmdVideoItemModel.fromJson(card);
      if (rules.acceptsVideo(item, recommendation: true)) result.add(item);
    }
    return result;
  }

  List<RcmdVideoItemAppModel> app(List<dynamic> cards) {
    final result = <RcmdVideoItemAppModel>[];
    for (final card in cards) {
      if (card is! Map<String, dynamic>) continue;
      final target = card['card_goto'];
      if (target == 'ad_av' ||
          target == 'ad_web_s' ||
          card['ad_info'] != null) {
        continue;
      }
      final args = card['args'];
      if (!rules.acceptsApp(
        safeToInt(args?['up_id']),
        zone: args?['tname'] as String?,
        playable: safeToInt(card['can_play']),
      )) {
        continue;
      }
      final item = RcmdVideoItemAppModel.fromJson(card);
      if (item.aid == null ||
          (target == 'bangumi' && item.param == null) ||
          (target == 'picture' && item.uri == null)) {
        continue;
      }
      if (rules.acceptsVideo(item, recommendation: true)) result.add(item);
    }
    return result;
  }

  List<HotVideoItemModel> _category(List<dynamic> rows, {required bool full}) {
    final result = <HotVideoItemModel>[];
    for (final row in rows) {
      final mid = safeToInt(row['owner']?['mid']);
      if (!rules.acceptsCategory(mid, row['tname'] as String?, full: full)) {
        continue;
      }
      final item = HotVideoItemModel.fromJson(row as Map<String, dynamic>);
      if (!full || rules.acceptsVideo(item)) result.add(item);
    }
    return result;
  }

  HotVideoListData popular(Map<String, dynamic>? data, {required bool full}) {
    final rows = data?['list'] as List? ?? const [];
    return HotVideoListData(
      list: _category(rows, full: full),
      noMore: data?['no_more'] == true || rows.isEmpty,
      rawCount: rows.length,
    );
  }

  List<RankEntry> ranking(List<dynamic> rows, {required bool full}) =>
      _category(rows, full: full).map<RankEntry>(RankedVideo.new).toList();

  List<HotVideoItemModel>? related(List<dynamic>? rows, {required bool full}) {
    if (rows == null) return null;
    final result = <HotVideoItemModel>[];
    for (final row in rows) {
      if (!rules.acceptsOwner(safeToInt(row['owner']?['mid']))) continue;
      final item = HotVideoItemModel.fromJson(row as Map<String, dynamic>);
      if (!full || rules.acceptsVideo(item)) result.add(item);
    }
    return result;
  }
}
