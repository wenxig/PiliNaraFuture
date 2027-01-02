import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';

/// Immutable target of a link. Highlighting and preview consumption belong to
/// the individual list, not to the link or the caller's arguments.
final class ReplyStart {
  const ReplyStart({this.root, this.secondary, this.preview});

  static ReplyStart from(Object? input) {
    if (input is! Map) return const ReplyStart();
    final preview = input[replyPreviewKey];
    return ReplyStart(
      root: commentId(input[rootRpIdKey]?.toString()),
      secondary: commentId(input[secondRpIdKey]?.toString()),
      preview: preview is VideoReplyPreview ? preview : null,
    );
  }

  final Int64? root;
  final Int64? secondary;
  final VideoReplyPreview? preview;
}
