import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/member_search/child/view.dart';
import 'package:pilinarafuture/pages/member_search/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/space/[mid]/search/params.dart';
import 'package:pilinarafuture/utils/utils.dart';

class MemberSearchPage extends StatefulWidget {
  const MemberSearchPage({
    super.key,
    required this.mid,
    this.uname,
    this.keyword,
    this.dynamics = false,
  });
  final String? keyword;
  final bool dynamics;
  final String mid;
  final String? uname;

  @override
  State<MemberSearchPage> createState() => _MemberSearchPageState();
}

class _MemberSearchPageState extends State<MemberSearchPage> {
  late final _controller = Get.put(
    MemberSearchController(widget.mid, widget.uname),
    tag: Utils.generateRandomString(8),
  );

  @override
  void initState() {
    super.initState();
    if (widget.dynamics) _controller.tabController.index = 1;
    _controller.tabController.addListener(_report);
    if (widget.keyword case final text?) {
      _controller.editingController.text = text;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _submit();
      });
    }
  }

  void _report() {
    if (!mounted) return;
    nav.updateAddress(
      ModalRoute.of(context)?.settings,
      memberSearchAddress(
        widget.mid,
        _controller.keyword,
        dynamics: _controller.tabController.index == 1,
      ),
    );
  }

  void _submit() {
    _controller.submit();
    _report();
  }

  @override
  void dispose() {
    _controller.tabController.removeListener(_report);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: tr('pages.member_search.view.tooltip_44ce7ae9'),
            onPressed: _submit,
            icon: const Icon(Icons.search, size: 22),
          ),
          const SizedBox(width: 10),
        ],
        title: TextField(
          autofocus: widget.keyword == null,
          focusNode: _controller.focusNode,
          controller: _controller.editingController,
          textInputAction: TextInputAction.search,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: tr('pages.member_search.view.hinttext_44ce7ae9'),
            visualDensity: .standard,
            border: InputBorder.none,
            suffixIcon: IconButton(
              tooltip: tr('pages.member_search.view.tooltip_1ef3de06'),
              icon: const Icon(Icons.clear, size: 22),
              onPressed: () {
                if (_controller.editingController.text.isNotEmpty) {
                  _controller.keyword = '';
                  _report();
                }
                _controller.onClear();
              },
            ),
          ),
          onSubmitted: (value) => _submit(),
          onChanged: (value) {
            if (value.isEmpty) {
              _controller.keyword = '';
              _report();
              _controller.hasData.value = false;
            }
          },
        ),
      ),
      body: ViewSafeArea(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SignalBuilder(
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
                              text: tr(
                                'pages.member_search.view.text_12bf8377',
                                [
                                  _controller.counts[0] != -1
                                      ? _controller.counts[0]
                                      : '',
                                ],
                              ),
                            ),
                          ),
                          SignalBuilder(
                            builder: (_) => Tab(
                              text: tr(
                                'pages.member_search.view.text_7e3ecf52',
                                [
                                  _controller.counts[1] != -1
                                      ? _controller.counts[1]
                                      : '',
                                ],
                              ),
                            ),
                          ),
                        ],
                        onTap: (index) {
                          if (!_controller.tabController.indexIsChanging) {
                            if (index == 0) {
                              _controller.arcCtr.animateToTop();
                            } else {
                              _controller.dynCtr.animateToTop();
                            }
                          }
                        },
                      ),
                      Expanded(
                        child: tabBarView(
                          controller: _controller.tabController,
                          children: [
                            MemberSearchChildPage(
                              controller: _controller.arcCtr,
                              searchType: .archive,
                            ),
                            MemberSearchChildPage(
                              controller: _controller.dynCtr,
                              searchType: .dynamic,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            SignalBuilder(
              builder: (_) => _controller.hasData.value
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: const Alignment(0, -0.5),
                      child: Text(
                        tr('pages.member_search.view.text_71b7d8d0', [
                          _controller.uname ?? widget.mid,
                        ]),
                        textAlign: TextAlign.center,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
