import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/pages/danmaku/entrance.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/settings/settings.dart';

part 'grade_card.dart';

class FeaturedDanmakuOverlay extends StatefulWidget {
  const FeaturedDanmakuOverlay({
    super.key,
    required this.aid,
    required this.cid,
    required this.player,
  });
  final int aid, cid;
  final PlPlayerController player;
  @override
  State<FeaturedDanmakuOverlay> createState() => _FeaturedDanmakuOverlayState();
}

class _FeaturedDanmakuOverlayState extends State<FeaturedDanmakuOverlay> {
  final cues = <FeaturedDanmakuCue>[];
  FeaturedDanmakuCue? active;

  @override
  void initState() {
    super.initState();
    widget.player.addPositionListener(update);
    load();
  }

  Future<void> load() async {
    try {
      final response = await biliHttp.get(
        Api.danmakuView,
        queryParameters: {'type': 1, 'pid': widget.aid, 'oid': widget.cid},
        options: Options(
          responseType: ResponseType.bytes,
          extra: {'account': activeAccounts.main},
        ),
      );
      if (!mounted) return;
      for (final command in DmWebViewReply.fromBuffer(
        response.data,
      ).commandDms) {
        final cue = FeaturedDanmakuCue.parse(
          command,
          submitGrade: (id, score) {
            if (!activeAccounts.main.isLogin) {
              return Future.value(
                Failure(tr('pages.danmaku.featured_overlay.error_18ea8aee')),
              );
            }
            return DanmakuHttp.grade(
              aid: widget.aid,
              cid: widget.cid,
              progress: widget.player.positionInMilliseconds,
              gradeId: id,
              score: score,
            );
          },
        );
        if (cue != null) cues.add(cue);
      }
      update(Duration(milliseconds: widget.player.positionInMilliseconds));
    } catch (e) {
      debugPrint('Loading featured danmaku: $e');
    }
  }

  void update(Duration position) {
    final ms = position.inMilliseconds;
    final next = cues
        .where((cue) => !cue.dismissed && ms >= cue.start && ms < cue.end)
        .firstOrNull;
    if (next != active) setState(() => active = next);
  }

  @override
  void dispose() {
    widget.player.removePositionListener(update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cue = active;
    if (cue == null) return const SizedBox.shrink();
    return StreamBuilder<double>(
      stream: prefs.watch(K.featuredDanmakuScale),
      initialData: prefs.read(K.featuredDanmakuScale),
      builder: (context, snapshot) => _buildCard(cue, snapshot.requireData),
    );
  }

  Widget _buildCard(FeaturedDanmakuCue cue, double multiplier) {
    final scale = 4 / 3 * multiplier.clamp(0.5, 2.5);
    return Align(
      alignment: cue.alignment,
      child: DanmakuEntrance(
        key: ObjectKey(cue),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Align(
            widthFactor: scale,
            heightFactor: scale,
            child: Transform.scale(
              scale: scale,
              child: cue.build(() {
                cue.dismissed = true;
                update(
                  Duration(milliseconds: widget.player.positionInMilliseconds),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

abstract class FeaturedDanmakuCue {
  static FeaturedDanmakuCue? parse(
    CommandDm command, {
    Future<LoadingState<void>> Function(int, int)? submitGrade,
  }) {
    try {
      return switch (command.command) {
        '#GRADE#' when submitGrade != null => _GradeCue(
          command.progress,
          jsonDecode(command.extra),
          submitGrade,
        ),
        '#VOTE#' => _VoteCue(command.progress, jsonDecode(command.extra)),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  final int start;
  int end;
  final Alignment alignment;
  bool dismissed = false;

  Widget build(VoidCallback onClose);

  FeaturedDanmakuCue(this.start, Map<String, dynamic> data)
    : end = start + (data['duration'] as int? ?? 5000),
      alignment = Alignment(
        ((data['posX_2'] as num? ?? 50) / 50 - 1).clamp(-1, 1),
        ((data['posY_2'] as num? ?? 50) / 50 - 1).clamp(-1, 1),
      );
}

class _VoteCue extends FeaturedDanmakuCue {
  _VoteCue(super.start, super.data)
    : id = data['vote_id'] as int,
      title = data['question'] as String,
      total = data['cnt'] as int,
      selected = data['my_vote'] as int? ?? 0,
      options = [
        for (final o in data['options'] as List)
          Option.fromJson({
            'opt_idx': o['idx'] as int,
            'opt_desc': o['desc'] as String,
            'cnt': o['cnt'] as int,
          }),
      ];

  @override
  Widget build(VoidCallback onClose) =>
      _VoteCard(key: ObjectKey(this), cue: this, onClose: onClose);

  final int id;
  final String title;
  int total, selected;
  List<Option> options;
  bool pending = false;
}

class _VoteCard extends StatefulWidget {
  const _VoteCard({super.key, required this.cue, required this.onClose});
  final _VoteCue cue;
  final VoidCallback onClose;
  @override
  State<_VoteCard> createState() => _VoteCardState();
}

class _VoteCardState extends State<_VoteCard> {
  Future<void> vote(int index) async {
    final cue = widget.cue;
    if (cue.pending || cue.selected != 0) return;
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(
        tr('pages.danmaku.featured_overlay.showtoast_41c64e9b'),
      );
      return;
    }
    cue.pending = true;
    try {
      final result = await DynamicsHttp.doVote(voteId: cue.id, votes: [index]);
      if (result case Success(:final response)) {
        cue
          ..selected = index
          ..total = response.joinNum
          ..options = response.options;
      } else {
        result.toast();
      }
    } catch (e) {
      SmartDialog.showToast(
        tr('pages.danmaku.featured_overlay.showtoast_bde421a1'),
      );
    } finally {
      cue.pending = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final cue = widget.cue;
    final voted = cue.selected != 0;
    return DefaultTextStyle(
      style: const TextStyle(color: Colors.white, fontSize: 13),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xd4303033),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _VoteLine(
                    label: cue.title,
                    count: voted
                        ? tr('pages.danmaku.featured_overlay.text_68b116d4', [
                            cue.total,
                          ])
                        : null,
                  ),
                ),
                PressTarget(
                  onTap: widget.onClose,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 16, color: Colors.white70),
                  ),
                ),
              ],
            ),
            for (final option in cue.options)
              _VoteRow(
                key: ValueKey(option.optIdx),
                option: option,
                total: cue.total,
                voted: voted,
                selected: cue.selected == option.optIdx,
                onTap: () => vote(option.optIdx!),
              ),
          ],
        ),
      ),
    );
  }
}

class _VoteRow extends StatelessWidget {
  const _VoteRow({
    super.key,
    required this.option,
    required this.total,
    required this.voted,
    required this.selected,
    required this.onTap,
  });
  final Option option;
  final int total;
  final bool voted, selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final fraction = total > 0 ? (option.cnt / total).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: PressTarget(
        onTap: voted ? null : onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: ColoredBox(
            color: const Color(0xbb202023),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: voted ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 750),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _VoteLine(
                  label: option.optDesc ?? '',
                  count: voted
                      ? tr('pages.danmaku.featured_overlay.text_24eba3a6', [
                          option.cnt,
                        ])
                      : null,
                  percent: '${(fraction * 100).round()}%',
                ),
              ),
              builder: (context, t, child) {
                final shrink = Curves.easeOut.transform((t / 0.65).clamp(0, 1));
                return ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 30),
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 1 - (1 - fraction) * shrink,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: selected
                                    ? [primary, primary.withValues(alpha: 0.8)]
                                    : const [
                                        Color(0xff656569),
                                        Color(0xff555558),
                                      ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      child!,
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _VoteLine extends StatelessWidget {
  const _VoteLine({required this.label, required this.count, this.percent});

  final String label;
  final String? count, percent;

  @override
  Widget build(BuildContext context) {
    final title = Text(label, maxLines: 2, overflow: TextOverflow.ellipsis);
    final votes = count;
    if (votes == null) return SizedBox(width: double.infinity, child: title);
    final style = DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    const gap = 4.0;
    final width =
        TextPainter.computeWidth(
          text: TextSpan(text: votes + (percent ?? ''), style: style),
          textDirection: Directionality.of(context),
          textScaler: scaler,
        ) +
        (percent == null ? 0 : gap);
    final stats = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.standard,
      curve: AppMotion.out,
      builder: (_, t, child) => Opacity(opacity: t, child: child),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: gap,
        children: [
          Text(votes),
          if (percent != null) Text(percent!),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (_, constraints) {
        // Keep at least two characters visible beside the results.
        if (width + gap + 2 * scaler.scale(style.fontSize!) <=
            constraints.maxWidth) {
          return Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: gap),
              stats,
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [title, stats],
        );
      },
    );
  }
}
