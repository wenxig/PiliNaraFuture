import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/featured.dart';
import 'package:pilinarafuture/features/danmaku/data/commands.dart';
import 'package:pilinarafuture/features/danmaku/presentation/entrance.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/settings/settings.dart';

export 'package:pilinarafuture/features/danmaku/application/featured.dart';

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
  final _read = RequestSlot();
  final _session = LatestIntent();
  late int _account;
  FeaturedTrack? _track;
  FeaturedDanmakuCue? active;
  late final _scale = prefs.watch(K.featuredDanmakuScale);

  @override
  void initState() {
    super.initState();
    widget.player.danmakuClock.addListener(update);
    _load();
  }

  @override
  void didUpdateWidget(FeaturedDanmakuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.player != oldWidget.player) {
      oldWidget.player.danmakuClock.removeListener(update);
      widget.player.danmakuClock.addListener(update);
    }
    if (widget.player != oldWidget.player ||
        widget.aid != oldWidget.aid ||
        widget.cid != oldWidget.cid ||
        _account != activeAccounts.revision) {
      _load();
    }
  }

  void _load() {
    _track = null;
    active = null;
    final valid = _session.begin();
    final owner = _account = activeAccounts.revision;
    final aid = widget.aid, cid = widget.cid;
    final player = widget.player;
    bool current() => valid() && owner == activeAccounts.revision;
    const cancelled = Failure(null, kind: FailureKind.cancelled);
    Future<LoadingState<void>> grade(int id, int score) async {
      if (!current()) return cancelled;
      if (!activeAccounts.main.isLogin) {
        return Failure(tr('pages.danmaku.featured_overlay.error_18ea8aee'));
      }
      final result = await DanmakuHttp.grade(
        aid: aid,
        cid: cid,
        progress: player.positionInMilliseconds,
        gradeId: id,
        score: score,
      );
      return current() ? result : cancelled;
    }

    Future<LoadingState<VoteInfo>> vote(int id, int option) async {
      if (!current()) return cancelled;
      if (!activeAccounts.main.isLogin) {
        return Failure(tr('pages.danmaku.featured_overlay.showtoast_41c64e9b'));
      }
      final result = await DynamicsHttp.doVote(voteId: id, votes: [option]);
      return current() ? result : cancelled;
    }

    _read.run((attempt) async {
      try {
        final commands = await fetchFeaturedCommands(aid, cid, attempt.token);
        if (!current()) return;
        _track = FeaturedTrack([
          for (final command in commands)
            ?FeaturedDanmakuCue.parse(
              command,
              submitGrade: grade,
              submitVote: vote,
            ),
        ]);
        update(player.danmakuClock.current(player.positionInMilliseconds));
      } catch (error) {
        if (current()) {
          debugPrint('Loading featured danmaku: ${error.runtimeType}');
        }
      }
    }, replace: true);
  }

  void update(DanmakuTime position) {
    if (_account != activeAccounts.revision) {
      setState(_load);
      return;
    }
    final next = _track?.at(position.ms);
    if (next != active) setState(() => active = next);
  }

  @override
  void dispose() {
    _session.cancel();
    _read.close();
    widget.player.danmakuClock.removeListener(update);
    super.dispose();
  }

  static Widget _transition(Widget child, Animation<double> animation) {
    final card = child as Align;
    return Align(
      alignment: card.alignment,
      child: DanmakuEntrance(animation: animation, child: card.child!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cue = active;
    return DanmakuTransition(
      transition: _transition,
      child: cue == null
          ? null
          : Align(
              key: ObjectKey(cue),
              alignment: Alignment(cue.x, cue.y),
              child: StreamBuilder<double>(
                stream: _scale,
                initialData: prefs.read(K.featuredDanmakuScale),
                builder: (context, snapshot) =>
                    _buildCard(cue, snapshot.requireData),
              ),
            ),
    );
  }

  Widget _buildCard(FeaturedDanmakuCue cue, double multiplier) {
    final scale = 4 / 3 * multiplier.clamp(.5, 2.5);
    return FittedBox(
      key: const ValueKey('featured-card'),
      fit: BoxFit.scaleDown,
      child: Align(
        widthFactor: scale,
        heightFactor: scale,
        child: Transform.scale(
          scale: scale,
          child: cue.build(() {
            cue.dismissed = true;
            update(
              widget.player.danmakuClock.current(
                widget.player.positionInMilliseconds,
              ),
            );
          }),
        ),
      ),
    );
  }
}

extension FeaturedCard on FeaturedDanmakuCue {
  Widget build(VoidCallback onClose) => switch (this) {
    final GradeCue cue => _GradeCard(
      key: ObjectKey(cue),
      cue: cue,
      onClose: onClose,
    ),
    final VoteCue cue => _VoteCard(
      key: ObjectKey(cue),
      cue: cue,
      onClose: onClose,
    ),
  };
}

class _VoteCard extends StatefulWidget {
  const _VoteCard({super.key, required this.cue, required this.onClose});
  final VoteCue cue;
  final VoidCallback onClose;
  @override
  State<_VoteCard> createState() => _VoteCardState();
}

class _VoteCardState extends State<_VoteCard> {
  Future<void> vote(int index) async {
    final cue = widget.cue;
    if (cue.pending || cue.selected != 0) return;
    try {
      final result = await cue.vote(index);
      if (!mounted) return;
      if (result.isSuccess) {
        setState(() {});
      } else {
        result.toast();
      }
    } catch (_) {
      if (mounted) {
        SmartDialog.showToast(
          tr('pages.danmaku.featured_overlay.showtoast_bde421a1'),
        );
      }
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
              duration: AppMotion.duration(
                context,
                const Duration(milliseconds: 750),
              ),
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
    final stats = EntryFade(
      duration: AppMotion.standard,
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
