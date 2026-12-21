import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/models/reply_settings.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class ReplySetting extends StatefulWidget {
  const ReplySetting({
    super.key,
    this.showAppBar = true,
    this.autoOpenKeywordFilter = false,
  });

  final bool showAppBar;
  final bool autoOpenKeywordFilter;

  @override
  State<ReplySetting> createState() => _ReplySettingState();
}

class _ReplySettingState extends State<ReplySetting> {
  final list = replySettings;
  int _level = Pref.replyMinLevel;

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenKeywordFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        // 关键词过滤不一定在首位（上游分栏后首项是「显示视频评论」），按标题定位
        for (final item in list) {
          if (item is NormalModel && item.id == SettingBoxKey.banWordForReply) {
            item.onTap?.call(context, () {
              if (mounted) {
                setState(() {});
              }
            });
            break;
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showAppBar = widget.showAppBar;
    final padding = MediaQuery.viewPaddingOf(context);
    final theme = Theme.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: showAppBar
          ? AppBar(title: Text(tr('pages.setting.reply_setting.text_29b79ba4')))
          : null,
      body: ListView(
        padding: EdgeInsets.only(
          left: showAppBar ? padding.left : 0,
          right: showAppBar ? padding.right : 0,
          bottom: padding.bottom + 100,
        ),
        children: [
          ...list.map((item) => item.widget),
          _buildLevelSlider(theme),
          ListTile(
            dense: true,
            subtitle: Text(
              tr('pages.setting.reply_setting.text_0a997366'),
              style: theme.textTheme.labelSmall!.copyWith(
                color: theme.colorScheme.outline.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelSlider(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: Text(tr('pages.setting.reply_setting.text_7f194cb4')),
          subtitle: Text(
            _level == 0
                ? tr('pages.setting.reply_setting.text_6744b4c6')
                : tr('pages.setting.reply_setting.text_1ebaaad9', [_level - 1]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(tr('pages.setting.reply_setting.text_166ee4c5')),
              Expanded(
                child: SettingsSlider(
                  min: 0,
                  max: 6,
                  divisions: 6,
                  value: _level.toDouble(),
                  formatValue: (v) => v.round() == 0
                      ? tr('pages.setting.reply_setting.label_3fd47edc')
                      : 'Lv${v.round()}',
                  onPreview: (v) => setState(() => _level = v.round()),
                  onCommit: (v) => Pref.replyMinLevel = v.round(),
                ),
              ),
              Text(tr('pages.setting.reply_setting.text_19b52801')),
            ],
          ),
        ),
      ],
    );
  }
}
