import 'package:flutter/widgets.dart' show GlobalKey;

import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';

/// The reply list needs a subject and a sheet host. A detail page can also
/// provide media controls and metadata. Shorts never instantiate a player
/// or consult another video page to read their discussion.
abstract class VideoDiscussion {
  int get aid;
  GlobalKey<MiniScaffoldState> get sheetKey;
  int get subject => aid;
  VideoType get videoType => VideoType.ugc;
  bool get nested => false;
  MentionItem? get mentionItem => null;
  ReplyPlayback? get playback => null;
  ReplyShare share() => const ReplyShare(video: true);
}

final class ClipDiscussion extends VideoDiscussion {
  ClipDiscussion(this.aid, {GlobalKey<MiniScaffoldState>? sheetKey})
    : sheetKey = sheetKey ?? GlobalKey<MiniScaffoldState>();
  @override
  final int aid;
  @override
  final GlobalKey<MiniScaffoldState> sheetKey;
}
