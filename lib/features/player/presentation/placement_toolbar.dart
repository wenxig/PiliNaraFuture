import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/alignment_preview.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Editing commands take the place of the sample progress track so a
/// control can be placed at the exact centre of the video.
class PlacementToolbar extends StatelessWidget {
  const PlacementToolbar({
    super.key,
    required this.placement,
    required this.onChange,
    required this.onSave,
    required this.onCancel,
    required this.saving,
    required this.offerDock,
    required this.dockKey,
    required this.landing,
    required this.accent,
  });

  final ControlPlacement placement;
  final ValueChanged<ControlPlacement> onChange;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final bool saving;
  final bool offerDock;
  final Key dockKey;
  final ValueListenable<DragLanding?> landing;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (offerDock) {
      return SizedBox(
        height: 48,
        child: Center(
          child: ValueListenableBuilder<DragLanding?>(
            valueListenable: landing,
            builder: (context, value, child) {
              final ready = value?.dock == true;
              return AnimatedContainer(
                key: dockKey,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppMotion.press,
                curve: AppMotion.out,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                height: 44,
                decoration: ShapeDecoration(
                  color: ready ? accent : const Color(0xff28272b),
                  shape: StadiumBorder(side: BorderSide(color: accent)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Icon(
                      Icons.move_to_inbox_outlined,
                      size: 20,
                      color: ready ? Colors.black : Colors.white,
                    ),
                    Flexible(
                      child: Text(
                        tr('player.layout.dock'),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ready ? Colors.black : Colors.white,
                        ),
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
    final compact = MediaQuery.textScalerOf(context).scale(14) > 19;
    final regions = tr('player.layout.regions');
    final save = saving
        ? tr(
            'plugin.pl_player.widgets.fullscreen_layout_editor.text_ff509c9b',
          )
        : tr(
            'plugin.pl_player.widgets.fullscreen_layout_editor.text_37b5a369',
          );
    void restoreRegions() => onChange(placement.configure(enabled: false));
    return SizedBox(
      height: 48,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Material(
          shape: const StadiumBorder(),
          color: const Color(0xff242327),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: tr(
                    'plugin.pl_player.widgets.fullscreen_layout_editor.text_2cd0f3be',
                  ),
                  onPressed: saving ? null : onCancel,
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
                if (compact)
                  IconButton(
                    tooltip: regions,
                    onPressed: saving ? null : restoreRegions,
                    icon: const Icon(
                      Icons.view_quilt_outlined,
                      color: Colors.white,
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: saving ? null : restoreRegions,
                    icon: const Icon(Icons.view_quilt_outlined, size: 18),
                    label: Text(regions),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                  ),
                IconButton(
                  key: const ValueKey('placement-snap'),
                  tooltip: tr('player.layout.snap'),
                  isSelected: placement.snap,
                  icon: const Icon(Icons.align_horizontal_center, size: 21),
                  style: IconButton.styleFrom(
                    backgroundColor: placement.snap
                        ? accent
                        : Colors.transparent,
                    foregroundColor: placement.snap
                        ? Colors.black
                        : Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () => onChange(
                          placement.configure(snap: !placement.snap),
                        ),
                ),
                IconButton(
                  tooltip: tr('player.layout.reset'),
                  icon: const Icon(Icons.settings_backup_restore, size: 21),
                  color: Colors.white,
                  disabledColor: Colors.white30,
                  onPressed: saving || placement.positions.isEmpty
                      ? null
                      : () => onChange(placement.reset()),
                ),
                if (compact)
                  IconButton.filled(
                    key: const ValueKey('placement-save'),
                    tooltip: save,
                    style: IconButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: saving ? null : onSave,
                    icon: const Icon(Icons.check),
                  )
                else
                  FilledButton(
                    key: const ValueKey('placement-save'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: saving ? null : onSave,
                    child: Text(save),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
