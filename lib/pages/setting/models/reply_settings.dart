import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide RefreshIndicator;

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/replies/presentation/appearance.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/pages/ai_reply_setting.dart';
import 'package:pilinarafuture/pages/setting/widgets/slider_dialog.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

List<SettingsModel> get replySettings => [
  NormalModel(
    title: tr('pages.setting.models.reply_settings.title_48750c8c'),
    leading: const Icon(Icons.smart_toy_outlined),
    onTap: (context, _) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const AiReplySetting()),
    ),
  ),
  NormalModel(
    title: tr('pages.setting.models.reply_settings.title_a39ad4f2'),
    getSubtitle: () => tr(
      'pages.setting.models.reply_settings.getsubtitle_1fa14d54',
      [Pref.foldDepth],
    ),
    leading: const Icon(Icons.compress),
    onTap: _showReplyDepthDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_bca3c575'),
    leading: const Icon(MdiIcons.commentTextOutline),
    setKey: SettingBoxKey.showVideoReply,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_c66ac131'),
    leading: const Icon(MdiIcons.commentTextOutline),
    setKey: SettingBoxKey.showBangumiReply,
    defaultVal: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.reply_settings.title_c76ddeb3'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_a3b83026'),
    leading: const Icon(Icons.compress),
    getTrailing: (theme) => Text(
      switch (ReplyDisplay.lineLimit(prefs)) {
        final lines? => tr(
          'pages.setting.models.reply_settings.text_bc148f7c',
          [lines],
        ),
        null => tr('reply.lines.unlimited'),
      },
      style: theme.textTheme.titleSmall,
    ),
    onTap: _showReplyLengthDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_79dd32ac'),
    leading: const Icon(Icons.message_outlined),
    setKey: SettingBoxKey.saveReply,
    defaultVal: true,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_0406589e'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_3e805ef9'),
    leading: const Icon(CustomIcons.shield_reply),
    setKey: SettingBoxKey.enableCommAntifraud,
    defaultVal: true,
  ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.reply_settings.title_11cbfeed'),
      leading: const Icon(FontAwesomeIcons.b, size: 22),
      setKey: SettingBoxKey.biliSendCommAntifraud,
      defaultVal: false,
    ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_0036f828'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_027902fb'),
    leading: const Icon(Icons.swap_horiz),
    setKey: SettingBoxKey.swapReplyLikeDislike,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_ac2ce62b'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_99f6d0d5'),
    leading: const Icon(Icons.search_outlined),
    setKey: SettingBoxKey.enableWordRe,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_e4629ad3'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_9180b261'),
    leading: const Icon(Icons.mode_comment_outlined),
    setKey: SettingBoxKey.defaultShowComment,
    defaultVal: false,
  ),
  PopupModel(
    title: tr('pages.setting.models.reply_settings.title_e4aabfe5'),
    leading: const Icon(Icons.whatshot_outlined),
    value: () => Pref.replySortType,
    items: ReplySortType.values.take(2),
    onSelected: (value, setState) =>
        prefs.write(K.replySortType.to(value.index)).whenComplete(setState),
  ),
  PopupModel(
    title: tr('pages.setting.models.reply_settings.title_ff51e6bb'),
    leading: const Icon(Icons.subdirectory_arrow_right_outlined),
    value: () => Pref.reply2SortType,
    items: ReplySortType.values.take(2),
    onSelected: (value, setState) =>
        prefs.write(K.reply2SortType.to(value.index)).whenComplete(setState),
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_f99704fe'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_e7f7a7ea'),
    leading: const Icon(CustomIcons.shopping_bag_not_interested),
    setKey: SettingBoxKey.antiGoodsReply,
    defaultVal: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.reply_settings.title_e5bb1f03'),
    getSubtitle: _replyAtBlockSubtitle,
    leading: const Icon(Icons.pin_outlined),
    onTap: _showReplyAtBlockDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_a732afb5'),
    leading: const Icon(Icons.alternate_email),
    setKey: SettingBoxKey.blockAtOnlyReply,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_ce12d7ce'),
    leading: const Icon(Icons.summarize),
    setKey: SettingBoxKey.filterIntro,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_26130b77'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_3dd2244e'),
    leading: const Icon(Icons.person_outline),
    setKey: SettingBoxKey.keepUpOwnerReply,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_a71feab2'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_6485f4fc'),
    leading: const Icon(Icons.vertical_align_top_outlined),
    setKey: SettingBoxKey.keepUpTopReply,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_155038e7'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_3b740e86'),
    leading: const Icon(Icons.thumb_up_outlined),
    setKey: SettingBoxKey.keepUpLikeReply,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.reply_settings.title_c7129e59'),
    subtitle: tr('pages.setting.models.reply_settings.subtitle_4466cb26'),
    leading: const Icon(Icons.mark_chat_read_outlined),
    setKey: SettingBoxKey.keepUpReplyReply,
    defaultVal: true,
  ),
  getListBanWordModel(
    title: tr('pages.setting.models.reply_settings.title_66b31cec'),
    key: K.banWordForReply,
    onChanged: (_) {},
  ),
  getListBanWordModel(
    title: tr('pages.setting.models.reply_settings.title_45643bf8'),
    key: K.banWordForReplyUpName,
    onChanged: (_) {},
    banScope: tr('pages.setting.models.reply_settings.banscope_7c21866e'),
  ),
  getListUidWithNameModel(
    title: tr('pages.setting.models.reply_settings.title_8a925dcb'),
    getUidsMap: () => people.hiddenReplies,
    setUidsMap: people.replaceReplies,
  ),
  getListUidWithNameModel(
    title: tr('pages.setting.models.reply_settings.title_c266d1d8'),
    leading: const Icon(Icons.person_add_alt_1_outlined),
    emptySubtitle: tr(
      'pages.setting.models.reply_settings.emptysubtitle_10f0109c',
    ),
    countSubtitleBuilder: (count) => tr(
      'pages.setting.models.reply_settings.countsubtitlebuilder_e7ff21a0',
      [count],
    ),
    getUidsMap: () => people.allowed,
    setUidsMap: people.replaceAllowed,
  ),
];

void _showReplyLengthDialog(BuildContext context, VoidCallback setState) {
  var replyLengthLimit = (ReplyDisplay.lineLimit(prefs) ?? 0).toString();
  var saving = false;
  showAppDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.reply_settings.text_c76ddeb3')),
      content: TextFormField(
        autofocus: true,
        initialValue: replyLengthLimit,
        keyboardType: TextInputType.number,
        onChanged: (value) => replyLengthLimit = value,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          suffixText: tr(
            'pages.setting.models.reply_settings.suffixtext_4cc7b000',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context),
          child: Text(
            tr('pages.setting.models.reply_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            if (saving) return;
            final lines = int.tryParse(replyLengthLimit);
            if (lines == null || lines < 0 || lines > 0x7fffffff) {
              SmartDialog.showToast(tr('settings.invalid'));
              return;
            }
            saving = true;
            final saved = await saveLocalChange(
              () => prefs.write(K.replyLengthLimit.to(lines)),
            );
            saving = false;
            if (!saved) return;
            setState();
            if (context.mounted) finishRoute(context);
          },
          child: Text(tr('pages.setting.models.reply_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

String _replyAtBlockSubtitle() {
  final blockReplyAtCount = Pref.blockReplyAtCount;
  if (blockReplyAtCount == null) {
    return tr(
      'pages.setting.models.reply_settings.replyatblocksubtitle_7df5c456',
    );
  }
  return tr(
    'pages.setting.models.reply_settings.replyatblocksubtitle_f4437b99',
    [blockReplyAtCount],
  );
}

Future<void> _showReplyAtBlockDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  var countStr = Pref.blockReplyAtCount?.toString();
  final result = await showAppDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.reply_settings.text_cdec2b9b')),
      content: TextFormField(
        autofocus: true,
        keyboardType: .number,
        initialValue: countStr,
        onChanged: (value) => countStr = value,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context, 0),
          child: Text(tr('pages.setting.models.reply_settings.text_7df5c456')),
        ),
        TextButton(
          onPressed: () => finishRoute(context),
          child: Text(
            tr('pages.setting.models.reply_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () {
            final count = int.tryParse(countStr ?? '');
            if (count == null) {
              SmartDialog.showToast(
                tr('pages.setting.models.model.showtoast_bed614ba'),
              );
              return;
            }
            finishRoute(context, count);
          },
          child: Text(tr('pages.setting.models.reply_settings.text_36f33ada')),
        ),
      ],
    ),
  );
  if (result == null) return;
  await prefs.write(K.blockReplyAtCount.optional(result > 0 ? result : null));
  if (context.mounted) setState();
}

Future<void> _showReplyDepthDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.reply_settings.text_a39ad4f2')),
      min: 0,
      max: 18,
      divisions: 19,
      precise: 0,
      value: Pref.foldDepth.toDouble(),
    ),
  );
  if (res != null) {
    prefs.write(K.foldDepth.to(res.toInt()));
    setState();
  }
}
