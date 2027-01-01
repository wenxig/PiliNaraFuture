import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart' show PbMap;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show IMSettingType, Setting;
import 'package:pilinarafuture/pages/whisper_settings/controller.dart';
import 'package:pilinarafuture/pages/whisper_settings/widgets/item.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class WhisperSettingsPage extends StatefulWidget {
  const WhisperSettingsPage({
    super.key,
    required this.imSettingType,
    this.onUpdate,
  });

  final IMSettingType imSettingType;
  final ValueChanged<Map<int, Setting>>? onUpdate;

  @override
  State<WhisperSettingsPage> createState() => _WhisperSettingsPageState();
}

class _WhisperSettingsPageState extends State<WhisperSettingsPage>
    with ModelOwner {
  late final WhisperSettingsController _controller;
  @override
  void initState() {
    super.initState();
    _controller = own(
      WhisperSettingsController(imSettingType: widget.imSettingType),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: SignalBuilder(builder: (_) => Text(_controller.title.value)),
      ),
      body: LoadView(
        source: _controller.loadingState,
        builder: (_, state) => _buildBody(theme, state),
      ),
    );
  }

  Future<bool> onSet(
    int key,
    PbMap<int, Setting> response,
    Setting item,
  ) async {
    final settings = {key: item};
    final res = await _controller.onSet(settings);
    if (res) {
      widget.onUpdate?.call(settings);
    }
    return res;
  }

  void onRedirect(
    ThemeData theme,
    int key,
    PbMap<int, Setting> response,
    Setting item,
  ) {
    if (item.redirect.settingPage.hasParentSettingType()) {
      openPage<void>(
        context,
        (_) => WhisperSettingsPage(
          imSettingType: item.redirect.settingPage.parentSettingType,
          onUpdate: (value) {
            if (!mounted) return;
            _controller.loadingState
              ..value.data[key]?.redirect.settingPage.subSettings.addAll(value)
              ..notifyMutation();
          },
        ),
      );
    } else if (item.redirect.hasWindowSelect()) {
      String? selected;
      showAppDialog(
        context: context,
        builder: (context) => SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          children: item.redirect.windowSelect.item.map(
            (e) {
              if (e.selected) {
                selected ??= e.text;
              }
              return DialogOption(
                onPressed: () async {
                  if (!e.selected) {
                    finishRoute(context);
                    for (final j in item.redirect.windowSelect.item) {
                      j.selected = false;
                    }
                    item.redirect.selectedSummary = e.text;
                    e.selected = true;
                    _controller.loadingState.notifyMutation();
                    final settings = {key: item};
                    final res = await _controller.onSet(settings);
                    if (!res) {
                      for (final j in item.redirect.windowSelect.item) {
                        j.selected = j.text == selected;
                      }
                      item.redirect.selectedSummary = selected!;
                      _controller.loadingState.notifyMutation();
                    }
                  }
                },
                child: Text(
                  e.text,
                  style: TextStyle(
                    fontSize: 14,
                    color: e.selected ? theme.colorScheme.primary : null,
                  ),
                ),
              );
            },
          ).toList(),
        ),
      );
    } else if (item.redirect.otherPage.hasUrl()) {
      if (item.redirect.title == '黑名单') {
        nav.open(RouteId.blackListPage);
      } else if (item.redirect.otherPage.url.startsWith('http')) {
        nav.open(
          RouteId.webview,
          parameters: {'url': item.redirect.otherPage.url},
        );
      } else {
        SmartDialog.showToast(item.redirect.otherPage.url);
      }
    } else if (item.redirect.settingPage.hasUrl()) {
      if (item.redirect.title == '消息屏蔽词') {
        nav.open(RouteId.whisperBlock);
      } else if (item.redirect.settingPage.url.startsWith('http')) {
        nav.open(
          RouteId.webview,
          parameters: {'url': item.redirect.settingPage.url},
        );
      } else {
        SmartDialog.showToast(item.redirect.settingPage.url);
      }
    }
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<PbMap<int, Setting>> loadingState,
  ) {
    switch (loadingState) {
      case Loading():
        return const SizedBox.shrink();
      case Success<PbMap<int, Setting>>(:final response):
        final divider = Divider(
          height: 1,
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        );
        return Builder(
          builder: (context) {
            final keys = response.keys.toList()..sort();
            return ListView.separated(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
              itemCount: keys.length,
              itemBuilder: (context, index) {
                final key = keys[index];
                final item = response[key]!;
                return ImSettingsItem(
                  item: item,
                  onSet: () => onSet(key, response, item),
                  onRedirect: () => onRedirect(theme, key, response, item),
                );
              },
              separatorBuilder: (context, index) => divider,
            );
          },
        );
      case Failure(:final errMsg):
        return scrollErrorWidget(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }
}
