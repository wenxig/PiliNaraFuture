import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/models/dynamics_settings.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class DynamicsSetting extends StatefulWidget {
  const DynamicsSetting({
    super.key,
    this.showAppBar = true,
    this.autoOpenKeywordFilter = false,
  });

  final bool showAppBar;
  final bool autoOpenKeywordFilter;

  @override
  State<DynamicsSetting> createState() => _DynamicsSettingState();
}

class _DynamicsSettingState extends State<DynamicsSetting> {
  final list = dynamicsSettings;

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenKeywordFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        for (final item in list) {
          if (item is NormalModel && item.id == SettingBoxKey.banWordForDyn) {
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
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(tr('pages.setting.dynamics_setting.text_224bcdd8')),
            )
          : null,
      body: ListView(
        padding: EdgeInsets.only(
          left: showAppBar ? padding.left : 0,
          right: showAppBar ? padding.right : 0,
          bottom: padding.bottom + 100,
        ),
        children: [
          ...list.map((item) => item.widget),
          ListTile(
            dense: true,
            subtitle: Text(
              tr('pages.setting.dynamics_setting.text_f880dcbd'),
              style: theme.textTheme.labelSmall!.copyWith(
                color: theme.colorScheme.outline.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
