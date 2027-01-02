import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/danmaku/rendering/mask/frame.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/related_picker.dart';

/// The page supplies content. Gestures, geometry and transitions remain with
/// the surface, and never reach into a concrete page or its navigation stack.
sealed class PlayerOverlay {
  const PlayerOverlay();
}

final class LiveOverlay extends PlayerOverlay {
  const LiveOverlay({required this.bottom, required this.roomId});
  final Widget bottom;
  final int Function() roomId;
}

abstract interface class VideoOverlay implements PlayerOverlay {
  ProgressMarkers get markers;
  ValueListenable<DanmakuMaskFrame?> get mask;
  bool get subtitlesActive;
  bool get showRelated;
  bool get endScreenVisible;
  bool get interactive;
  int? get durationMs;
  Widget related(GlobalKey<RelatedPickerState> key);
  Widget toolbar(BuildContext context, Size size);
  Map<PlayerLayoutControl, Widget?> floating(
    BuildContext context,
    Size size,
    FullscreenLayout layout,
  );
  Future<void> exportClip(BuildContext context);
}
