import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/i18n/reply_strings.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class FilteredRepliesButton extends StatelessWidget {
  const FilteredRepliesButton({
    super.key,
    required this.oid,
    this.replyType,
    this.rootId,
  });

  final String oid;
  final int? replyType;
  final String? rootId;

  List<FilteredReply> _rows(ReplyFilter filter) =>
      filter.filteredFor(oid, replyType: replyType, rootId: rootId);

  @override
  Widget build(BuildContext context) {
    final filter = ReplyFilter.instance;
    return ValueListenableBuilder<int>(
      valueListenable: filter.filteredChanges,
      builder: (context, _, _) {
        final count = filter.filteredCount(
          oid,
          replyType: replyType,
          rootId: rootId,
        );
        return FloatingActionButton.small(
          heroTag: null,
          tooltip: count == 0
              ? tr('common.widgets.filtered_replies.tooltip_bc835f29')
              : tr('common.widgets.filtered_replies.tooltip_079e5917', [count]),
          onPressed: () => showAppSheet<void>(
            context: context,
            useRootNavigator: true,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (context) => FractionallySizedBox(
              heightFactor: 0.62,
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    ListTile(
                      title: Text(
                        tr('common.widgets.filtered_replies.text_bc835f29'),
                      ),
                      trailing: IconButton(
                        tooltip: tr(
                          'common.widgets.filtered_replies.tooltip_3fd47edc',
                        ),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                    Expanded(
                      child: ValueListenableBuilder<int>(
                        valueListenable: filter.filteredChanges,
                        builder: (context, _, _) {
                          final rows = _rows(filter);
                          if (rows.isEmpty) {
                            return Center(
                              child: Text(
                                tr(
                                  'common.widgets.filtered_replies.text_a72b8dab',
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            itemCount: rows.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            separatorBuilder: (_, _) => const Divider(),
                            itemBuilder: (context, index) {
                              final row = rows[index];
                              final sample = row.sample;
                              return Padding(
                                key: ValueKey((sample.oid, sample.id)),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (sample.username.isNotEmpty)
                                      Text(
                                        sample.username,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge,
                                      ),
                                    SelectableText(
                                      sample.text.isEmpty
                                          ? tr(
                                              'common.widgets.filtered_replies.selectabletext_45248cc1',
                                            )
                                          : sample.text,
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${row.decision['origin'] == 'ai' ? tr('common.widgets.filtered_replies.text_11fb682b') : tr('common.widgets.filtered_replies.text_1123245d')} · ${replyReason(row.decision['reason'])}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                        AcquitReplyButton(
                                          comment: sample.toJson(),
                                          decision: row.decision,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          child: Badge.count(
            count: count,
            isLabelVisible: count != 0,
            child: const Icon(Icons.filter_list),
          ),
        );
      },
    );
  }
}

class AcquitReplyButton extends StatefulWidget {
  const AcquitReplyButton({
    super.key,
    required this.comment,
    required this.decision,
  });

  final Json comment, decision;

  @override
  State<AcquitReplyButton> createState() => _AcquitReplyButtonState();
}

class _AcquitReplyButtonState extends State<AcquitReplyButton> {
  bool _saving = false;

  Future<void> _acquit(ReplyFilter filter) async {
    setState(() => _saving = true);
    try {
      await filter.acquit(widget.comment, widget.decision);
      SmartDialog.showToast(
        tr('common.widgets.filtered_replies.showtoast_ac31d03f'),
      );
    } catch (_) {
      SmartDialog.showToast(
        tr('common.widgets.filtered_replies.showtoast_74f93e78'),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ReplyFilter.instance;
    if (!filter.canAcquit(widget.comment, widget.decision)) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      onPressed: _saving ? null : () => _acquit(filter),
      icon: const Icon(Icons.restore),
      label: Text(tr('common.widgets.filtered_replies.text_ec51e144')),
    );
  }
}
