import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/dynamics/presentation/ballot.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show VoteCard;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

Widget buildVoteCard(
  BuildContext context,
  ColorScheme colorScheme,
  VoteCard voteCard,
) {
  return InkWell(
    onTap: () => showVoteDialog(context, voteCard.voteId.toInt()),
    child: Padding(
      padding: const .symmetric(horizontal: 12, vertical: 6),
      child: Row(
        spacing: 10,
        children: [
          Container(
            decoration: BoxDecoration(
              color: colorScheme.onInverseSurface,
              borderRadius: const .all(.circular(8)),
            ),
            width: 60,
            height: 42,
            child: Icon(
              Icons.bar_chart_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(voteCard.title, maxLines: 1, overflow: .ellipsis),
                Text(
                  tr('pages.common.reply.vote.reply_vote_item.text_9d9ec405', [
                    NumUtils.numFormat(voteCard.count.toInt()),
                  ]),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: TextStyle(fontSize: 13, color: colorScheme.outline),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
