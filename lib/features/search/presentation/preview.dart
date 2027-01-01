import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';

/// The parent changes the key when the search context changes. Do not retain
/// a previous account's text for the outgoing animation.
class SearchCommentPreview extends StatelessWidget {
  const SearchCommentPreview({
    super.key,
    required this.read,
    required this.onTap,
  });
  final Future<VideoReplyPreview?> read;
  final ValueChanged<VideoReplyPreview> onTap;

  @override
  Widget build(BuildContext context) => FutureBuilder<VideoReplyPreview?>(
    future: read,
    builder: (context, snapshot) {
      final preview = snapshot.data;
      final colorScheme = ColorScheme.of(context);
      return ListMorph(
        open: preview != null,
        child: preview == null
            ? const SizedBox.shrink()
            : InkWell(
                onTap: () => onTap(preview),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Style.safeSpace,
                    vertical: 6,
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 14,
                        color: colorScheme.outline,
                      ),
                      Expanded(
                        child: Text(
                          '${preview.author}：${preview.text}',
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
