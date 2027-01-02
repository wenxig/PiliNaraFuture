import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyControl;

Widget replyActionBarLayout({
  required List<Widget> leftButtons,
  Widget? rightButton,
  required bool noPad,
}) {
  return Row(
    crossAxisAlignment: .start,
    spacing: 2,
    children: [
      if (!noPad) const SizedBox(width: 36),
      Expanded(
        child: Wrap(
          spacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: leftButtons,
        ),
      ),
      ?rightButton,
      const SizedBox(width: 5),
    ],
  );
}

class ReplyActionLabels extends StatelessWidget {
  const ReplyActionLabels({
    super.key,
    required this.control,
    required this.firstOnly,
    required this.textStyle,
    required this.noPad,
  });

  final ReplyControl control;
  final bool firstOnly;
  final TextStyle textStyle;
  final bool noPad;

  @override
  Widget build(BuildContext context) {
    final labels = control.cardLabels.map((label) => label.textContent);
    final text = firstOnly ? labels.first : labels.join('  ');
    if (!control.upLike && !text.contains('UP主觉得很赞')) {
      return Text(
        text,
        style: textStyle.copyWith(color: ColorScheme.of(context).secondary),
      );
    }

    // 操作栏起点为 0 或 38，换行时与正文的 6 或 45 对齐。
    return Padding(
      padding: EdgeInsets.only(left: noPad ? 6 : 7, top: 4, bottom: 4),
      child: PBadge(
        text: text,
        type: .secondary,
        isStack: false,
        isBold: false,
        padding: const .symmetric(horizontal: 6, vertical: 3),
      ),
    );
  }
}
