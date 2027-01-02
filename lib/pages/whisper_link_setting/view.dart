import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/application/conversation.dart';
import 'package:pilinarafuture/features/messages/data/conversation.dart';
import 'package:pilinarafuture/features/people/presentation/report_member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/im_user_infos/datum.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class WhisperLinkSettingPage extends StatefulWidget {
  const WhisperLinkSettingPage({super.key, required this.talkerUid});

  final int talkerUid;

  @override
  State<WhisperLinkSettingPage> createState() => _WhisperLinkSettingPageState();
}

class _WhisperLinkSettingPageState extends State<WhisperLinkSettingPage>
    with ModelOwner {
  late final _controller = own(
    ConversationSettings(ConversationRequests(widget.talkerUid)),
  );

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final divider = Divider(
      height: 12,
      thickness: 12,
      color: theme.colorScheme.outline.withValues(alpha: 0.1),
    );
    final divider2 = Divider(
      height: 1,
      indent: 16,
      color: theme.colorScheme.outline.withValues(alpha: 0.1),
    );
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.whisper_link_setting.view.text_1e06eb86')),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
        ),
        children: [
          divider,
          LoadView(
            source: _controller.userState,
            builder: (_, state) => _buildUserInfo(theme, divider, state),
          ),
          _switch(
            .push,
            tr('pages.whisper_link_setting.view.text_666ebfa0'),
            subtitle: tr('pages.whisper_link_setting.view.text_545a8501'),
          ),
          divider2,
          _switch(.pin, tr('pages.whisper_link_setting.view.text_856e892a')),
          divider2,
          _switch(.mute, tr('pages.whisper_link_setting.view.text_5c3604c3')),
          divider,
          _switch(.block, tr('pages.whisper_link_setting.view.text_010bbe20')),
          divider2,
          ListTile(
            dense: true,
            onTap: () => showMemberReportDialog(
              context,
              name: _controller.userState.peek().dataOrNull?.firstOrNull?.name,
              mid: widget.talkerUid,
            ),
            title: Text(
              tr('pages.whisper_link_setting.view.text_d2433b5a'),
              style: const TextStyle(fontSize: 14),
            ),
            trailing: Icon(
              Icons.keyboard_arrow_right,
              color: theme.colorScheme.outline,
            ),
          ),
          divider,
        ],
      ),
    );
  }

  Future<void> _change(ConversationOption option, bool enabled) async {
    final prompt = switch ((option, enabled)) {
      (ConversationOption.block, true) => (
        tr('pages.whisper_link_setting.controller.text_0ae26775'),
        tr('pages.whisper_link_setting.controller.text_42c0aff9'),
      ),
      (ConversationOption.push, false) => (
        tr('pages.whisper_link_setting.controller.text_2f825f33'),
        tr('pages.whisper_link_setting.controller.text_545a8501'),
      ),
      _ => null,
    };
    final failure = await _controller.change(
      option,
      enabled,
      confirm: prompt == null
          ? null
          : () => showConfirmDialog(
              context: context,
              title: Text(prompt.$1),
              content: Text(prompt.$2),
            ),
    );
    if (mounted) failure?.toast();
  }

  Widget _switch(ConversationOption option, String label, {String? subtitle}) =>
      SignalBuilder(
        builder: (context) {
          final saving = _controller.saving(option);
          return switch (_controller[option].value) {
            Success(response: final value?) => ListTile(
              dense: true,
              onTap: saving ? null : () => _change(option, !value),
              title: Text(label, style: const TextStyle(fontSize: 14)),
              subtitle: subtitle == null
                  ? null
                  : Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: ColorScheme.of(context).outline,
                      ),
                    ),
              trailing: Transform.scale(
                alignment: Alignment.centerRight,
                scale: .8,
                child: Switch(
                  value: value,
                  onChanged: saving ? null : (next) => _change(option, next),
                ),
              ),
            ),
            Failure(:final errMsg) => _errWidget(
              errMsg,
              () => _controller.load(option),
            ),
            _ => const SizedBox.shrink(),
          };
        },
      );

  Widget _buildUserInfo(
    ThemeData theme,
    Widget divider,
    LoadingState<List<ImUserInfosData>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => const SizedBox.shrink(),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(
                    builder: (context) {
                      final ImUserInfosData item = response.first;
                      return ListTile(
                        onTap: () => nav.space(item.mid),
                        leading: PendantAvatar(
                          item.face,
                          size: 42,
                          badgeSize: 14,
                          vipStatus: item.vip?.status,
                          pendantImage: item.pendant?.image,
                          officialType: item.official?.type,
                        ),
                        title: Text(
                          item.name!,
                          style: TextStyle(
                            fontSize: 14,
                            color:
                                item.vip?.status != null &&
                                    item.vip!.status > 0 &&
                                    item.vip?.type == 2
                                ? theme.colorScheme.vipColor
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          tr('pages.whisper_link_setting.view.text_af7f2c18', [
                            item.mid,
                            item.sign?.isNotEmpty == true
                                ? '\n${item.sign}'
                                : '',
                          ]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.outline,
                          ),
                        ),
                        trailing: Icon(
                          size: 22,
                          Icons.keyboard_arrow_right,
                          color: theme.colorScheme.outline,
                        ),
                      );
                    },
                  ),
                  divider,
                ],
              )
            : const SizedBox.shrink(),
      Failure(:final errMsg) => _errWidget(errMsg, _controller.getUserInfo),
    };
  }

  Widget _errWidget(String? errMsg, VoidCallback onTap) {
    return PressTarget(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(errMsg ?? '', textAlign: TextAlign.center),
      ),
    );
  }
}
