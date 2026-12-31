import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space_audio/item.dart';
import 'package:pilinarafuture/pages/member_audio/controller.dart';
import 'package:pilinarafuture/pages/member_audio/widgets/item.dart';
import 'package:pilinarafuture/utils/grid.dart';

class MemberAudio extends StatefulWidget {
  const MemberAudio({super.key, required this.heroTag, required this.mid});

  final String? heroTag;
  final int mid;

  @override
  State<MemberAudio> createState() => _MemberAudioState();
}

class _MemberAudioState extends State<MemberAudio>
    with AutomaticKeepAliveClientMixin, GridMixin {
  late final MemberAudioController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      MemberAudioController(widget.mid),
      tag: widget.heroTag,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = ColorScheme.of(context);
    return refreshIndicator(
      isClampingScrollPhysics: true,
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: SignalBuilder(
              builder: (_) =>
                  _buildBody(colorScheme, _controller.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;

  Widget _buildBody(
    ColorScheme colorScheme,
    LoadingState<List<SpaceAudioItem>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => linearLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverMainAxisGroup(
                slivers: [
                  SliverFloatingHeaderWidget(
                    backgroundColor: colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2.5, 8, 2.5),
                      child: Row(
                        children: [
                          Text(
                            tr('pages.member_audio.view.text_339f5c02', [
                              _controller.totalSize ?? 0,
                            ]),
                            style: const TextStyle(fontSize: 13),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: TextButton.icon(
                              style: Style.buttonStyle,
                              onPressed: _controller.toViewPlayAll,
                              icon: Icon(
                                Icons.play_circle_outline_rounded,
                                size: 16,
                                color: colorScheme.secondary,
                              ),
                              label: Text(
                                tr('pages.member_audio.view.text_6e6523fc'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colorScheme.secondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverGrid.builder(
                    gridDelegate: gridDelegate,
                    itemBuilder: (context, index) {
                      if (index == response.length - 1) {
                        _controller.onLoadMore();
                      }
                      return MemberAudioItem(response[index]);
                    },
                    itemCount: response.length,
                  ),
                ],
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }
}
