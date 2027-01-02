import 'dart:async';
import 'dart:math' show min;

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/m3e_loading_indicator.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/sheet_grip.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart'
    show DetailItem;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/refresh.dart';

Future<void> showAudioQueue(
  BuildContext context, {
  required AudioQueue queue,
  required ValueChanged<AudioTrack> choose,
}) async {
  if (queue.window.peek().items.isEmpty) {
    await queue.reload();
    if (!context.mounted ||
        ModalRoute.isCurrentOf(context) != true ||
        queue.window.peek().items.isEmpty) {
      return;
    }
  }
  await showAppSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
    ),
    builder: (_) => _QueueSheet(queue: queue, choose: choose),
  );
}

class _QueueSheet extends StatefulWidget {
  const _QueueSheet({required this.queue, required this.choose});
  final AudioQueue queue;
  final ValueChanged<AudioTrack> choose;
  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  late final _scroll = ScrollController(
    initialScrollOffset: 45.0 * (widget.queue.window.peek().current ?? 0),
  );
  List<DetailItem>? _requested;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _choose(DetailItem item, {Int64? part}) {
    if (!dismissRoute(context)) return;
    final selection = widget.queue.choose(item, part: part);
    if (selection != null) widget.choose(selection);
  }

  void _requestNext(List<DetailItem> items) {
    if (identical(_requested, items)) return;
    _requested = items;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          ModalRoute.isCurrentOf(context) == true &&
          identical(widget.queue.window.peek().items, items)) {
        unawaited(widget.queue.loadNext());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return FractionallySizedBox(
      heightFactor:
          PlatformUtils.isMobile &&
              MediaQuery.orientationOf(context) == Orientation.landscape
          ? 1.0
          : .7,
      alignment: Alignment.bottomCenter,
      child: Column(
        children: [
          const SheetGrip(),
          Expanded(
            child: Material(
              type: .transparency,
              child: SignalBuilder(builder: _list),
            ),
          ),
          Divider(height: 1, color: colorScheme.outline.withValues(alpha: .1)),
          Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: InkWell(
              onTap: () => dismissRoute(context),
              child: SizedBox(
                height: 45,
                child: Center(
                  child: Text(
                    tr('pages.audio.view.text_3fd47edc'),
                    style: TextStyle(color: colorScheme.outline),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context) {
    final view = widget.queue.window.value;
    final items = view.items;
    final list = CustomScrollView(
      controller: _scroll,
      physics: view.hasPrevious ? const AlwaysScrollableScrollPhysics() : null,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 100,
          ),
          sliver: SliverList.builder(
            itemCount: items.length,
            findChildIndexCallback: (key) {
              if (key is! ObjectKey) return null;
              final index = items.indexWhere(
                (item) => identical(item, key.value),
              );
              return index < 0 ? null : index;
            },
            itemBuilder: (context, index) {
              if (view.hasNext && index == items.length - 1) {
                _requestNext(items);
              }
              final item = items[index];
              final active = index == view.current;
              final pending = index == view.pending;
              final colors = ColorScheme.of(context);
              final Widget? trailing = pending
                  ? const M3ELoadingIndicator(size: Size.square(22))
                  : active
                  ? null
                  : iconButton(
                      tooltip: tr('audio.remove'),
                      icon: const Icon(Icons.clear),
                      onPressed: () => widget.queue.remove(item),
                      iconColor: colors.outline,
                      size: 28,
                      iconSize: 18,
                    );
              final key = ObjectKey(item);
              if (item.parts.length < 2) {
                return ListTile(
                  key: key,
                  dense: true,
                  minTileHeight: 45,
                  onTap: () => _choose(item),
                  title: _Title(item.arc.title, active: active),
                  trailing: trailing,
                );
              }
              return MorphExpansionTile(
                key: key,
                dense: true,
                minTileHeight: 45,
                initiallyExpanded: active,
                collapsedIconColor: active ? colors.primary : null,
                iconColor: active ? null : colors.onSurfaceVariant,
                title: _Title(item.arc.title, active: active, parent: true),
                trailing: trailing,
                children: [
                  for (final part in item.parts)
                    ListTile(
                      dense: true,
                      minTileHeight: 45,
                      contentPadding: const EdgeInsetsDirectional.only(
                        start: 56,
                        end: 24,
                      ),
                      onTap: () => _choose(item, part: part.subId),
                      title: _Title(
                        part.title,
                        part: true,
                        active: active && view.part == part.subId,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
    if (!view.hasPrevious) return list;
    return AppRefresh(
      onRefresh: widget.queue.loadPrevious,
      isClampingScrollPhysics: true,
      child: list,
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(
    this.text, {
    required this.active,
    this.parent = false,
    this.part = false,
  });
  final String text;
  final bool active;
  final bool parent;
  final bool part;
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final title = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 14,
        color: active
            ? colors.primary
            : (part ? colors.onSurfaceVariant : null),
        fontWeight: active ? FontWeight.bold : null,
      ),
    );
    if (!active || parent) return title;
    return Semantics(
      selected: true,
      child: Row(
        spacing: 6,
        children: [
          if (MediaQuery.disableAnimationsOf(context))
            Icon(Icons.equalizer, size: 16, color: colors.primary)
          else
            Image.asset(
              Assets.livingChart,
              width: 16,
              height: 16,
              cacheWidth: 16.cacheSize(context),
              color: colors.primary,
              excludeFromSemantics: true,
            ),
          Expanded(child: title),
        ],
      ),
    );
  }
}
