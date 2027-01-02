import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

/// One paragraph for both material glyphs and their labels. Each glyph
/// carries a localized spoken name, independent of the font's codepoint.
class VideoStatistics extends StatelessWidget {
  const VideoStatistics({
    super.key,
    required this.views,
    required this.danmaku,
    this.showDanmaku = true,
    this.published,
    this.compact = false,
  });
  final int? views;
  final int? danmaku;
  final bool showDanmaku;
  final String? published;
  final bool compact;

  static TextSpan _icon(StatType type, Color color) {
    final glyph = type.iconData;
    assert(!glyph.matchTextDirection);
    return TextSpan(
      text: String.fromCharCode(glyph.codePoint),
      semanticsLabel: type.label,
      style: TextStyle(
        inherit: false,
        fontFamily: glyph.fontFamily,
        package: glyph.fontPackage,
        fontFamilyFallback: glyph.fontFamilyFallback,
        fontSize: 13,
        height: 1,
        leadingDistribution: TextLeadingDistribution.even,
        color: color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.outline.withValues(alpha: .8);
    final scaler = MediaQuery.textScalerOf(context);
    final date = published;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            _icon(.play, color),
            TextSpan(text: '\u2009${NumUtils.numFormat(views)}'),
            if (showDanmaku) ...[
              TextSpan(text: compact ? '\u2004' : '\u2002\u2009'),
              _icon(.danmaku, color),
              TextSpan(text: '\u2009${NumUtils.numFormat(danmaku)}'),
            ],
            if (date != null && date.isNotEmpty)
              TextSpan(
                text: '\u2002$date',
                style: TextStyle(
                  fontSize: scaler.scale(theme.textTheme.labelSmall!.fontSize!),
                ),
              ),
          ],
        ),
        style: TextStyle(fontSize: scaler.scale(12), color: color),
        // Scale each text size independently. Icon dimensions stay in logical pixels.
        textScaler: TextScaler.noScaling,
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}
