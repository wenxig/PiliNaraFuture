import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/presentation/private_page.dart';
import 'package:pilinarafuture/features/messages/application/preferences.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show IMSettingType, Setting, SelectItem;
import 'package:pilinarafuture/pages/whisper_settings/controller.dart';
import 'package:pilinarafuture/pages/whisper_settings/widgets/item.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class WhisperSettingsPage extends StatelessWidget {
  const WhisperSettingsPage({
    super.key,
    required this.imSettingType,
    this.onUpdate,
  });

  final IMSettingType imSettingType;
  final ValueChanged<Map<int, Setting>>? onUpdate;

  @override
  Widget build(BuildContext context) =>
      PrivatePage(child: _Settings(page: this));
}

class _Settings extends StatefulWidget {
  const _Settings({required this.page});
  final WhisperSettingsPage page;
  @override
  State<_Settings> createState() => _WhisperSettingsPageState();
}

class _WhisperSettingsPageState extends State<_Settings> with ModelOwner {
  late final WhisperSettingsController _controller;
  @override
  void initState() {
    super.initState();
    _controller = own(
      WhisperSettingsController(imSettingType: widget.page.imSettingType),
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

  Future<void> onSet(
    MessagePreference field,
    Setting item, [
    SelectItem? choice,
  ]) async {
    final res = await field.update(item, choice);
    if (!mounted || !_controller.current) return;
    if (res case Success(:final response)) {
      widget.page.onUpdate?.call({field.key: response});
    } else {
      res.toast();
    }
  }

  void onRedirect(MessagePreference field, Setting item) {
    if (item.redirect.settingPage.hasParentSettingType()) {
      openPage<void>(
        context,
        (_) => WhisperSettingsPage(
          imSettingType: item.redirect.settingPage.parentSettingType,
          onUpdate: field.children,
        ),
      );
    } else if (item.redirect.hasWindowSelect()) {
      showAppDialog<void>(
        context: context,
        builder: (context) => SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          children: item.redirect.windowSelect.item.map(
            (e) {
              return DialogOption(
                onPressed: () {
                  dismissRoute(context);
                  if (mounted && !e.selected) onSet(field, item, e);
                },
                child: Text(
                  e.text,
                  style: TextStyle(
                    fontSize: 14,
                    color: e.selected ? ColorScheme.of(context).primary : null,
                  ),
                ),
              );
            },
          ).toList(),
        ),
      );
    } else if (item.redirect.otherPage.hasUrl()) {
      if (item.redirect.title == '黑名单') {
        nav.open<void>(RouteId.blackListPage);
      } else if (item.redirect.otherPage.url.startsWith('http')) {
        nav.open<void>(
          RouteId.webview,
          parameters: {'url': item.redirect.otherPage.url},
        );
      } else {
        SmartDialog.showToast(item.redirect.otherPage.url);
      }
    } else if (item.redirect.settingPage.hasUrl()) {
      if (item.redirect.title == '消息屏蔽词') {
        nav.open<void>(RouteId.whisperBlock);
      } else if (item.redirect.settingPage.url.startsWith('http')) {
        nav.open<void>(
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
    LoadingState<List<MessagePreference>> loadingState,
  ) {
    switch (loadingState) {
      case Loading():
        return const SizedBox.shrink();
      case Success<List<MessagePreference>>(:final response):
        final divider = Divider(
          height: 1,
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        );
        return ListView.separated(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
          ),
          itemCount: response.length,
          itemBuilder: (context, index) {
            final field = response[index];
            return SignalBuilder(
              key: ValueKey(field.key),
              builder: (_) {
                final (:item, :saving) = field.state.value;
                return ImSettingsItem(
                  item: item,
                  saving: saving,
                  onSet: (choice) => onSet(field, item, choice),
                  onRedirect: () => onRedirect(field, item),
                );
              },
            );
          },
          separatorBuilder: (_, _) => divider,
        );
      case Failure(:final errMsg):
        return scrollErrorWidget(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }
}
