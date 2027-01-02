import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/storage_utils.dart';

Future<bool> exportReplyFeedback() => ReplyFeedback.export(
  save: (bytes) => StorageUtils.saveBytes2File(
    mimeType: 'application/zip',
    name: 'ai-reply-${DateTime.now().millisecondsSinceEpoch}.zip',
    bytes: bytes,
  ),
  openIssue: () => LinkOpener.open(
    'https://github.com/wenxig/PiliNaraFuture/issues/new?template=ai-model-feedback.yml',
  ),
);
