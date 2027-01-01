import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/emote_tooltip.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView, platformClampingPhysics;
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_type.dart';
import 'package:pilinarafuture/models_new/live/live_emote/datum.dart';
import 'package:pilinarafuture/models_new/live/live_emote/emoticon.dart';
import 'package:pilinarafuture/pages/live_emote/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class LiveEmotePanel extends StatefulWidget {
  final int roomId;
  final void Function(Emoticon emote, double? width, double? height) onChoose;
  final ValueChanged<Emoticon> onSendEmoticonUnique;
  const LiveEmotePanel({
    super.key,
    required this.roomId,
    required this.onChoose,
    required this.onSendEmoticonUnique,
  });

  @override
  State<LiveEmotePanel> createState() => _LiveEmotePanelState();
}

class _LiveEmotePanelState extends State<LiveEmotePanel>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final _emotePanelController = own(
    LiveEmotePanelController(widget.roomId),
  );

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LoadView(
      source: _emotePanelController.loadingState,
      builder: (_, state) => _buildBody(state),
    );
  }

  Widget _buildBody(LoadingState<List<LiveEmoteDatum>?> loadingState) {
    late final theme = Theme.of(context);
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? AppTabs(
                length: response.length,
                child: Column(
                  children: [
                    Expanded(
                      child: tabBarView(
                        children: response.map((item) {
                          final emote = item.emoticons;
                          if (emote == null || emote.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          final first = emote.first;
                          final widthFac = first.width == null
                              ? 1.0
                              : max(1.0, first.width! / 80);
                          final heightFac = first.height == null
                              ? 1.0
                              : max(1.0, first.height! / 80);
                          final width = widthFac * 38;
                          final height = heightFac * 38;
                          return GridView.builder(
                            physics: platformClampingPhysics,
                            padding: const .all(12),
                            gridDelegate:
                                SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: widthFac * 40,
                                  mainAxisExtent: heightFac * 40,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                            itemCount: emote.length,
                            itemBuilder: (context, index) {
                              final e = emote[index];
                              return Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(6),
                                  ),
                                  onTap: () {
                                    if (item.pkgType == 3) {
                                      widget.onChoose(e, width, height);
                                    } else {
                                      widget.onSendEmoticonUnique(e);
                                    }
                                  },
                                  child: emoteTooltipBuilder(
                                    enable: true,
                                    size: 70,
                                    colorScheme: theme.colorScheme,
                                    url: e.url,
                                    emote: e.emoji,
                                    triggerMode: kTriggerMode,
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: NetworkImgLayer(
                                        fit: BoxFit.contain,
                                        src: e.url,
                                        width: width,
                                        height: height,
                                        type: ImageType.emote,
                                        quality: item.pkgType == 3 ? 1 : 80,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.1),
                    ),
                    TabBar(
                      padding: const EdgeInsets.only(right: 60),
                      dividerColor: Colors.transparent,
                      dividerHeight: 0,
                      isScrollable: true,
                      tabs: response
                          .map(
                            (item) => Padding(
                              padding: const EdgeInsets.all(8),
                              child: NetworkImgLayer(
                                width: 24,
                                height: 24,
                                type: ImageType.emote,
                                src: item.currentCover,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
                  ],
                ),
              )
            : _errorWidget(),
      Failure(:final errMsg) => _errorWidget(errMsg),
    };
  }

  Widget _errorWidget([String? errMsg]) => Center(
    child: TextButton.icon(
      onPressed: _emotePanelController.onReload,
      icon: const Icon(Icons.refresh),
      label: Text(errMsg ?? tr('pages.live_emote.view.text_d807d365')),
    ),
  );
}
