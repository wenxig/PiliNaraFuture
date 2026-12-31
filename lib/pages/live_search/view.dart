import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/live_search/child/view.dart';
import 'package:pilinarafuture/pages/live_search/controller.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LiveSearchPage extends StatefulWidget {
  const LiveSearchPage({super.key});

  @override
  State<LiveSearchPage> createState() => _LiveSearchPageState();
}

class _LiveSearchPageState extends State<LiveSearchPage> {
  final _controller = Get.put(
    LiveSearchController(),
    tag: Utils.generateRandomString(8),
  );

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: tr('pages.live_search.view.tooltip_44ce7ae9'),
            onPressed: _controller.submit,
            icon: const Icon(Icons.search, size: 22),
          ),
          const SizedBox(width: 10),
        ],
        title: TextField(
          autofocus: true,
          focusNode: _controller.focusNode,
          controller: _controller.editingController,
          textInputAction: TextInputAction.search,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: tr('pages.live_search.view.hinttext_57308faa'),
            visualDensity: .standard,
            border: InputBorder.none,
            suffixIcon: IconButton(
              tooltip: tr('pages.live_search.view.tooltip_1ef3de06'),
              icon: const Icon(Icons.clear, size: 22),
              onPressed: _controller.onClear,
            ),
          ),
          onSubmitted: (value) => _controller.submit(),
          onChanged: (value) {
            if (value.isEmpty) {
              _controller.hasData.value = false;
            }
          },
        ),
      ),
      body: ViewSafeArea(
        child: SignalBuilder(
          builder: (_) {
            return Opacity(
              opacity: _controller.hasData.value ? 1 : 0,
              child: Column(
                children: [
                  TabBar(
                    controller: _controller.tabController,
                    tabs: [
                      SignalBuilder(
                        builder: (_) => Tab(
                          text: tr('pages.live_search.view.text_b2488ca5', [
                            _controller.counts[0] != -1
                                ? _controller.counts[0]
                                : '',
                          ]),
                        ),
                      ),
                      SignalBuilder(
                        builder: (_) => Tab(
                          text: tr('pages.live_search.view.text_a64ee598', [
                            _controller.counts[1] != -1
                                ? _controller.counts[1]
                                : '',
                          ]),
                        ),
                      ),
                    ],
                    onTap: (index) {
                      if (!_controller.tabController.indexIsChanging) {
                        if (index == 0) {
                          _controller.roomCtr.animateToTop();
                        } else {
                          _controller.userCtr.animateToTop();
                        }
                      }
                    },
                  ),
                  Expanded(
                    child: tabBarView(
                      controller: _controller.tabController,
                      children: [
                        LiveSearchChildPage(
                          controller: _controller.roomCtr,
                          searchType: .room,
                        ),
                        LiveSearchChildPage(
                          controller: _controller.userCtr,
                          searchType: .user,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
