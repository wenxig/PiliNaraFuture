import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class ShortsComments extends StatefulWidget {
  const ShortsComments({
    super.key,
    required this.aid,
    required this.intro,
    required this.count,
    required this.onCountChanged,
  });

  final int aid;
  final String intro;
  final int count;
  final ValueChanged<int> onCountChanged;

  @override
  State<ShortsComments> createState() => _ShortsCommentsState();
}

class _ShortsCommentsState extends State<ShortsComments> {
  late final _tag = Utils.makeHeroTag('shorts-${widget.aid}');
  final _sheetKey = GlobalKey<MiniScaffoldState>();
  late final VideoReplyController _controller;
  late final EffectCleanup _stopCounting;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      VideoReplyController(
        heroTag: _tag,
        standalone: (aid: widget.aid, sheetKey: _sheetKey),
      )..intro = widget.intro,
      tag: _tag,
    );
    _stopCounting = _controller.count.listenChanges(
      (count) => widget.onCountChanged(count),
    );
  }

  @override
  void dispose() {
    _stopCounting();
    Get.delete<VideoReplyController>(tag: _tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.72,
    child: MiniScaffold(
      key: _sheetKey,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SignalBuilder(
              builder: (_) {
                final count = _controller.count.value;
                return Text(
                  tr('pages.shorts.comments.text_b6803bbd', [
                    NumUtils.numFormat(count < 0 ? widget.count : count),
                  ]),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(child: VideoReplyPanel(heroTag: _tag, isNested: false)),
        ],
      ),
    ),
  );
}
