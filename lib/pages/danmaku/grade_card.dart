part of 'featured_overlay.dart';

class _GradeCard extends StatefulWidget {
  const _GradeCard({super.key, required this.cue, required this.onClose});
  final GradeCue cue;
  final VoidCallback onClose;
  @override
  State<_GradeCard> createState() => _GradeCardState();
}

class _GradeCardState extends State<_GradeCard>
    with SingleTickerProviderStateMixin {
  static const gold = Color(0xffffb112);
  late final animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
    value: widget.cue.score > 0 ? 1 : 0,
  );
  int tentative = 0;

  Future<void> rate(int score) async {
    final cue = widget.cue;
    if (cue.pending || cue.score > 0) return;
    setState(() => tentative = score);
    final hold = Future<void>.delayed(const Duration(milliseconds: 500));
    try {
      final result = await cue.rate(score);
      if (!mounted) return;
      if (result.isSuccess) {
        await hold;
        if (!mounted) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          animation.value = 1;
        } else {
          animation.forward(from: 0);
        }
      } else {
        result.toast();
      }
    } catch (_) {
      if (mounted) {
        SmartDialog.showToast(
          tr('pages.danmaku.grade_card.showtoast_cc98097b'),
        );
      }
    } finally {
      if (mounted) setState(() => tentative = 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && animation.isAnimating) {
      animation.value = 1;
    }
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cue = widget.cue;
    final selected = tentative > 0 ? tentative : cue.score;
    final count = appLocale == chineseLocale && cue.count >= 10000
        ? '${(cue.count / 10000).toStringAsFixed(1)}万'
        : '${cue.count}';
    return DefaultTextStyle(
      style: const TextStyle(color: Colors.white, fontSize: 13),
      child: Container(
        width: 244,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xd4303033),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    cue.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr('pages.danmaku.grade_card.text_9d9ec405', [count]),
                      maxLines: 1,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
                PressTarget(
                  onTap: widget.onClose,
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(Icons.close, size: 14, color: Colors.white70),
                  ),
                ),
              ],
            ),
            AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final t = animation.value;
                return SizedBox(
                  height: 36,
                  child: Stack(
                    children: [
                      for (var i = 0; i < 5; i++) star(i, t, selected),
                      if (t > 0)
                        Positioned(
                          right: 0,
                          bottom: 1,
                          child: Opacity(
                            opacity: t,
                            child: Row(
                              children: [
                                Text(
                                  tr('pages.danmaku.grade_card.text_acf531be'),
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                ClipRect(
                                  child: FractionalTranslation(
                                    translation: Offset(0, 1 - t),
                                    child: Text(
                                      (cue.average *
                                              Curves.easeOut.transform(t))
                                          .toStringAsFixed(1),
                                      style: const TextStyle(
                                        color: gold,
                                        fontSize: 22,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget star(int index, double timeline, int selected) {
    final t = Curves.easeOut.transform(
      ((timeline - index * 0.09) / 0.64).clamp(0, 1),
    );
    final filled = (index + 1) * 2 <= selected;
    return Positioned(
      left: index * (47 - 24 * t),
      top: 5 * t,
      child: Semantics(
        button: true,
        label: tr('pages.danmaku.grade_card.label_17e211ec', [index + 1]),
        child: PressTarget(
          behavior: HitTestBehavior.opaque,
          onTap: selected == 0 ? () => rate((index + 1) * 2) : null,
          child: SizedBox(
            width: 36 - 14 * t,
            height: 34,
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              color: filled ? gold : Colors.white,
              size: 30 - 10 * t,
            ),
          ),
        ),
      ),
    );
  }
}
