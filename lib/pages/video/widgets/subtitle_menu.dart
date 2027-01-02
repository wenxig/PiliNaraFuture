import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/controller.dart';

class SubtitleMenu extends StatelessWidget {
  const SubtitleMenu({
    super.key,
    required this.videoDetailController,
    required this.width,
  });
  final VideoDetailController videoDetailController;
  final double width;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      if (videoDetailController.subtitles.isNotEmpty) {
        final val = videoDetailController.vttSubtitlesIndex.value;
        return StaticPopupMenuButton<int>(
          tooltip: tr('plugin.pl_player.view.view.tooltip_60033a3b'),
          requestFocus: false,
          initialValue: val,
          color: Colors.black.withValues(alpha: 0.8),
          menuPadding: EdgeInsets.zero,
          menuItemOuterPadding: EdgeInsets.zero,
          menuItemStateLayerColor: Colors.white,
          itemBuilder: (context) {
            final current = videoDetailController.guardSource();
            // 只有一条字幕时退回旧版单列菜单
            // 两条以上才用主/副双栏面板
            if (videoDetailController.subtitles.length < 2) {
              return [
                PopupMenuItem<int>(
                  value: 0,
                  height: 35,
                  onTap: () {
                    if (current()) videoDetailController.setSubtitle(0);
                  },
                  child: Text(
                    tr('plugin.pl_player.view.view.text_b479f4bb'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ),
                ...videoDetailController.subtitles.mapIndexed((i, e) {
                  return PopupMenuItem<int>(
                    value: i + 1,
                    height: 35,
                    onTap: () {
                      if (current()) videoDetailController.setSubtitle(i + 1);
                    },
                    child: Text(
                      e.lanDoc ?? e.lan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const .new(color: Colors.white, fontSize: 13),
                    ),
                  );
                }),
              ];
            }
            return [
              // 主/副字幕双栏选择面板,点击不关闭菜单,可连续设置
              PopupMenuItem<int>(
                enabled: false,
                padding: EdgeInsets.zero,
                child: _SubtitleSelectPanel(
                  current: current,
                  controller: videoDetailController,
                ),
              ),
            ];
          },
          child: SizedBox(
            width: width,
            height: 30,
            child: !videoDetailController.subtitlesActive
                ? const Icon(
                    Icons.closed_caption_off_outlined,
                    size: 22,
                    color: Colors.white,
                  )
                : const Icon(
                    Icons.closed_caption_off_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
          ),
        );
      }
      return const SizedBox.shrink();
    },
  );
}

/// 主/副字幕双栏选择面板(双语字幕)。
/// 左栏选主字幕(mpv sid),右栏选副字幕(mpv secondary-sid),
/// 同一轨不能同时为主副,已被另一栏选中的项置灰。
class _SubtitleSelectPanel extends StatelessWidget {
  const _SubtitleSelectPanel({required this.controller, required this.current});
  final bool Function() current;

  final VideoDetailController controller;

  static const _headerStyle = TextStyle(color: Colors.white70, fontSize: 12);
  static const _itemStyle = TextStyle(color: Colors.white, fontSize: 13);
  static const _disabledStyle = TextStyle(color: Colors.white38, fontSize: 13);

  Widget _item({
    required String label,
    required bool selected,
    required bool disabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: disabled
          ? null
          : () {
              if (current()) onTap();
            },
      child: Container(
        height: 35,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: disabled ? _disabledStyle : _itemStyle,
              ),
            ),
            if (selected)
              const Icon(Icons.check, size: 16, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _column({
    required String title,
    required int selectedIndex,
    required int disabledIndex,
    required ValueChanged<int> onSelect,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 32,
          child: Center(child: Text(title, style: _headerStyle)),
        ),
        _item(
          label: tr('plugin.pl_player.view.view.label_3fd47edc'),
          selected: selectedIndex == 0,
          disabled: false,
          onTap: () => onSelect(0),
        ),
        ...controller.subtitles.mapIndexed(
          (i, e) => _item(
            label: e.lanDoc ?? e.lan,
            selected: selectedIndex == i + 1,
            disabled: disabledIndex == i + 1,
            onTap: () => onSelect(i + 1),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        final primary = controller.vttSubtitlesIndex.value;
        final secondary = controller.vttSecondarySubtitlesIndex.value;
        return SizedBox(
          width: 300,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _column(
                    title: tr('plugin.pl_player.view.view.title_ed8689fc'),
                    selectedIndex: primary,
                    disabledIndex: secondary,
                    onSelect: controller.setSubtitle,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Colors.white24,
                ),
                Expanded(
                  child: _column(
                    title: tr('plugin.pl_player.view.view.title_ea3b8c9e'),
                    selectedIndex: secondary,
                    disabledIndex: primary,
                    onSelect: controller.setSecondarySubtitle,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
