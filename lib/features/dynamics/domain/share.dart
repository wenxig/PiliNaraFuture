import 'package:pilinarafuture/models/dynamics/result.dart';

/// The same destination is used for a shared post and for its replies.
final class DynamicShare {
  const DynamicShare(this.url, this.label, {this.playable = false, this.badge});
  final String url;
  final String label;
  final bool playable;
  final String? badge;

  factory DynamicShare.from(DynamicItemModel item) {
    final post = 'bilibili://following/detail/${item.idStr}';
    final major = item.modules.moduleDynamic?.major;
    switch (item.type) {
      case 'DYNAMIC_TYPE_AV':
        if (item.basic?.commentIdStr case final id? when id.isNotEmpty) {
          return DynamicShare(
            'bilibili://video/$id',
            'share.video',
            playable: true,
          );
        }
      case 'DYNAMIC_TYPE_ARTICLE':
        return DynamicShare(post, 'share.article');
      case 'DYNAMIC_TYPE_LIVE_RCMD':
        if (major?.liveRcmd?.roomId case final id?) {
          return DynamicShare(
            'bilibili://live/$id',
            'share.live',
            playable: true,
          );
        }
      case 'DYNAMIC_TYPE_UGC_SEASON':
        if (major?.ugcSeason?.aid case final id?) {
          return DynamicShare(
            'bilibili://video/$id',
            'share.collection',
            playable: true,
          );
        }
      case 'DYNAMIC_TYPE_PGC':
      case 'DYNAMIC_TYPE_PGC_UNION':
        if (major?.pgc?.epid case final id?) {
          return DynamicShare(
            'bilibili://pgc/season/ep/$id',
            'share.anime',
            playable: true,
            badge: major?.pgc?.badge?.text,
          );
        }
      case 'DYNAMIC_TYPE_MEDIALIST':
        if (major?.medialist?.id case final id?) {
          return DynamicShare(
            'bilibili://medialist/detail/$id',
            'share.folder',
          );
        }
    }
    return DynamicShare(post, 'share.post');
  }
}
