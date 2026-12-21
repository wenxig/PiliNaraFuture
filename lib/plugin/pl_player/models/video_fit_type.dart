import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:material_ui/material_ui.dart' show BoxFit;

enum VideoFitType {
  fill('player.videoFit.fill', boxFit: BoxFit.fill),
  contain('player.videoFit.contain', boxFit: BoxFit.contain),
  cover('player.videoFit.cover', boxFit: BoxFit.cover),
  fitWidth('player.videoFit.fitWidth', boxFit: BoxFit.fitWidth),
  fitHeight('player.videoFit.fitHeight', boxFit: BoxFit.fitHeight),
  none('player.videoFit.none', boxFit: BoxFit.none),
  scaleDown('player.videoFit.scaleDown', boxFit: BoxFit.scaleDown),
  ratio_4x3('player.videoFit.ratio_4x3', aspectRatio: 4 / 3),
  ratio_16x9('player.videoFit.ratio_16x9', aspectRatio: Style.aspectRatio16x9);

  String get desc => tr(_descKey);
  final String _descKey;
  final BoxFit boxFit;
  final double? aspectRatio;
  const VideoFitType(
    this._descKey, {
    this.boxFit = BoxFit.contain,
    this.aspectRatio,
  });
}
