import 'package:fixnum/fixnum.dart' show Int64;

const replyPreviewKey = 'videoReplyPreview';
const rootRpIdKey = 'comment_root_id';
const secondRpIdKey = 'comment_secondary_id';

Int64? commentId(String? raw) {
  if (raw == null || !RegExp(r'^[1-9]\d{0,18}$').hasMatch(raw)) return null;
  final id = Int64.parseInt(raw);
  return id > Int64.ZERO && id.toString() == raw ? id : null;
}

(Int64? rootRpId, Int64? secondRpId) parseCommentId(
  Map<String, String> queryParameters,
) {
  final root = queryParameters[rootRpIdKey];
  final secondary = queryParameters[secondRpIdKey];
  return (
    commentId(root),
    commentId(secondary),
  );
}
