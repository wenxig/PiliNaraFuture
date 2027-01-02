import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show SelectItem, Setting, SettingSwitch;

class ImSettingsItem extends StatelessWidget {
  const ImSettingsItem({
    super.key,
    required this.item,
    required this.onSet,
    required this.saving,
    required this.onRedirect,
  });

  final Setting item;
  final ValueChanged<SelectItem?> onSet;
  final bool saving;
  final VoidCallback onRedirect;

  @override
  Widget build(BuildContext context) {
    const titleStyle = TextStyle(fontSize: 14);
    final colorScheme = ColorScheme.of(context);
    final outline = colorScheme.outline;
    final subtitleStyle = TextStyle(fontSize: 13, color: outline);

    if (item.hasSwitch_1()) {
      return AppListTile(
        dense: true,
        enabled: !saving,
        onTap: saving ? null : () => onSet(null),
        title: Text(
          item.switch_1.title,
          style: titleStyle,
        ),
        subtitle: item.switch_1.hasSubtitle()
            ? Text(item.switch_1.subtitle, style: subtitleStyle)
            : null,
        trailing: Transform.scale(
          alignment: Alignment.centerRight,
          scale: 0.8,
          child: Switch(
            value: item.switch_1.switchOn,
            onChanged: saving ? null : (_) => onSet(null),
          ),
        ),
      );
    }

    if (item.hasRedirect()) {
      SelectItem? selected;
      SettingSwitch? sw1tch;
      if (item.redirect.settingPage.subSettings.isNotEmpty) {
        for (final subItem in item.redirect.settingPage.subSettings.values) {
          if (subItem.hasSelect()) {
            for (final i in subItem.select.item) {
              if (i.selected) {
                selected = i;
                break;
              }
            }
          } else if (subItem.hasSwitch_1()) {
            if (subItem.switch_1.switchOn) {
              sw1tch = subItem.switch_1;
              break;
            }
          }
        }
      }
      return AppListTile(
        dense: true,
        enabled: !saving,
        onTap: saving ? null : onRedirect,
        title: Text(
          item.redirect.title,
          style: titleStyle,
        ),
        subtitle: item.redirect.hasSubtitle()
            ? Text(item.redirect.subtitle, style: subtitleStyle)
            : null,
        trailing: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * .38,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  selected?.text ??
                      sw1tch?.title ??
                      item.redirect.selectedSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: subtitleStyle,
                ),
              ),
              Icon(color: outline, Icons.keyboard_arrow_right),
            ],
          ),
        ),
      );
    }

    if (item.hasSelect()) {
      late final divider = Divider(
        height: 1,
        indent: 16,
        color: outline.withValues(alpha: 0.1),
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(
          max(0, item.select.item.length * 2 - 1),
          (index) {
            if (index.isOdd) {
              return divider;
            }
            final e = item.select.item[index ~/ 2];
            return AppListTile(
              dense: true,
              enabled: !saving,
              onTap: saving || e.selected ? null : () => onSet(e),
              title: Text(e.text, style: titleStyle),
              trailing: AnimatedSwitcher(
                duration: AppMotion.duration(context, AppMotion.press),
                child: e.selected
                    ? Icon(size: 20, Icons.check, color: colorScheme.primary)
                    : const SizedBox.square(dimension: 20),
              ),
            );
          },
        ),
      );
    }

    if (item.hasText()) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(item.text.text, style: subtitleStyle),
      );
    }
    return const SizedBox.shrink();
  }
}
