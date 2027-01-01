import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/live/application/chat.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/features/live/presentation/chat_feed.dart';

typedef ChatRowBuilder = Widget Function(BuildContext, ChatEntry);

/// Offset zero is the latest message. No post-layout correction or animation
/// to an estimated extent is required when rows have different heights.
class LiveChatList extends StatefulWidget {
  const LiveChatList({
    super.key,
    required this.feed,
    required this.rowBuilder,
    required this.jumpButton,
    this.physics,
    this.controller,
  });

  final ChatFeed feed;
  final ChatRowBuilder rowBuilder;
  final Widget Function(VoidCallback jump) jumpButton;
  final ScrollPhysics? physics;
  final ScrollController? controller;

  @override
  State<LiveChatList> createState() => _LiveChatListState();
}

class _LiveChatListState extends State<LiveChatList> {
  ScrollController? _local;
  ScrollController get _scroll =>
      widget.controller ??
      (_local ??= ScrollController(keepScrollOffset: false));
  late List<ChatLine> _lines;
  int _incoming = 0;

  void _attach() {
    _lines = widget.feed.lines;
    _incoming = 0;
    widget.feed.addListener(_received);
  }

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(LiveChatList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.feed, widget.feed)) {
      oldWidget.feed.removeListener(_received);
      _attach();
    }
  }

  void _received() {
    final count = widget.feed.arrivals;
    setState(() {
      _incoming = count <= 4 && !widget.feed.reading.value ? count : 0;
      _lines = widget.feed.lines;
    });
  }

  bool _onScroll(ScrollNotification event) {
    if (event.depth != 0) return false;
    final pixels = event.metrics.pixels;
    if (event is UserScrollNotification) {
      if (event.direction == ScrollDirection.reverse) widget.feed.readOlder();
      if (event.direction == ScrollDirection.forward && pixels <= 100) {
        widget.feed.follow();
      }
    } else if (event is ScrollEndNotification && pixels <= 1) {
      widget.feed.follow();
    }
    return false;
  }

  void _jump() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    widget.feed.follow();
  }

  @override
  void dispose() {
    widget.feed.removeListener(_received);
    _local?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines;
    final animate =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ListView.builder(
              controller: _scroll,
              physics: widget.physics,
              reverse: true,
              shrinkWrap: true,
              primary: false,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: lines.length,
              findChildIndexCallback: (key) {
                if (lines.isEmpty ||
                    key is! ObjectKey ||
                    key.value is! ChatLine) {
                  return null;
                }
                final line = key.value! as ChatLine;
                final index = lines.first.ordinal - line.ordinal;
                return index >= 0 &&
                        index < lines.length &&
                        identical(lines[index], line)
                    ? index
                    : null;
              },
              itemBuilder: (_, index) {
                final line = lines[index];
                return _ChatRow(
                  key: ObjectKey(line),
                  entry: line.entry,
                  first: index == lines.length - 1,
                  animate: animate && index < _incoming,
                  builder: widget.rowBuilder,
                );
              },
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 0,
          child: ValueListenableBuilder<bool>(
            valueListenable: widget.feed.reading,
            builder: (_, reading, child) => Reveal(
              visible: reading,
              alignment: Alignment.bottomRight,
              child: child!,
            ),
            child: widget.jumpButton(_jump),
          ),
        ),
      ],
    );
  }
}

/// Preserve recognizers, emote frames and active gestures across insertions.
/// Recreate the content only if the builder or inherited dependencies change.
class _ChatRow extends StatefulWidget {
  const _ChatRow({
    required super.key,
    required this.entry,
    required this.first,
    required this.animate,
    required this.builder,
  });

  final ChatEntry entry;
  final bool first;
  final bool animate;
  final ChatRowBuilder builder;
  @override
  State<_ChatRow> createState() => _ChatRowState();
}

class _ChatRowState extends State<_ChatRow> {
  Widget? _content;
  late final bool _enter = widget.animate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _content = null;
  }

  @override
  void didUpdateWidget(_ChatRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.builder != widget.builder ||
        oldWidget.entry != widget.entry) {
      _content = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: EdgeInsets.only(top: widget.first ? 0 : 6),
      child: _content ??= widget.builder(context, widget.entry),
    );
    if (!_enter) return row;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.duration(context, AppMotion.feedback),
      curve: AppMotion.out,
      builder: (_, value, child) {
        final progress = reduced ? 1.0 : value;
        return ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: progress,
            child: Opacity(opacity: progress, child: child),
          ),
        );
      },
      child: row,
    );
  }
}
