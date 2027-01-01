import 'package:flutter_svg/svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/extra_hittest_stack.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/pendant_lookup.dart';
import 'package:pilinarafuture/design/avatar_badge_type.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_type.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';

class PendantAvatar extends StatelessWidget {
  const PendantAvatar(
    this.url, {
    super.key,
    required double size,
    double? badgeSize,
    int? vipStatus,
    int? officialType,
    this.pendantImage,
    this.mid,
    this.guardFrame,
    this.frameScale = 1.75,
    this.pendentOffset = 6,
    this.roomId,
    this.liveBottom,
    this.liveFontSize,
    this.onTap,
  }) : preferredSize = size,
       badgeSize = badgeSize ?? size / 3,
       badgeType = officialType == null || officialType < 0
           ? vipStatus != null && vipStatus > 0
                 ? .vip
                 : .none
           : officialType == 0
           ? .person
           : officialType == 1
           ? .institution
           : .none;

  static bool showDecorate = prefs.read(K.showDecorate);

  final BadgeType badgeType;
  final String? url;
  final double preferredSize;
  final double badgeSize;
  final String? pendantImage;
  final Object? mid;
  final String? guardFrame;
  final double frameScale;
  final double pendentOffset;
  final int? roomId;
  final double? liveBottom;
  final double? liveFontSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse('$mid');
    if (showDecorate &&
        id != null &&
        id > 0 &&
        pendantImage?.isNotEmpty != true) {
      return FutureBuilder<String?>(
        key: ValueKey(id),
        future: pendantLookup.resolve(
          id,
          active: () =>
              showDecorate &&
              context.mounted &&
              identical(context.widget, this),
        ),
        builder: (context, snapshot) => _buildAvatar(context, snapshot.data),
      );
    }
    return _buildAvatar(context, pendantImage);
  }

  Widget _buildAvatar(BuildContext context, String? pendantImage) {
    final colorScheme = Theme.of(context).colorScheme;
    final showPendant = showDecorate && pendantImage?.isNotEmpty == true;
    final frame = showPendant ? pendantImage : guardFrame;
    final size = showPendant ? preferredSize - pendentOffset : preferredSize;
    Widget? pendant;
    if (frame != null && frame.isNotEmpty) {
      final pendantSize = size * (showPendant ? frameScale : 1.35);
      pendant = Positioned(
        top: (preferredSize - pendantSize) / 2,
        child: IgnorePointer(
          child: NetworkImgLayer(
            type: .emote,
            quality: 100,
            width: pendantSize,
            height: pendantSize,
            src: frame,
            getPlaceHolder: () => const SizedBox.shrink(),
          ),
        ),
      );
    }
    Widget avatar = NetworkImgLayer(
      src: url,
      width: size,
      height: size,
      type: ImageType.avatar,
    );
    if (onTap != null) {
      avatar = PressTarget(behavior: .opaque, onTap: onTap, child: avatar);
    }
    Widget child = ExtraHitTestStack(
      clipBehavior: .none,
      alignment: .center,
      children: [
        avatar,
        ?pendant,
        if (roomId != null)
          _buildLive(colorScheme)
        else if (badgeType != .none)
          _buildBadge(context, colorScheme),
      ],
    );
    if (showPendant) {
      return SizedBox.square(dimension: preferredSize, child: child);
    }
    return child;
  }

  Widget _buildLive(ColorScheme colorScheme) {
    final fontSize = liveFontSize ?? 13.0;
    return Positioned(
      bottom: liveBottom ?? 0.0,
      child: PressTarget(
        onTap: () => nav.live(roomId),
        child: Container(
          padding: const .symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: Style.mdRadius,
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(
                size: fontSize + 3,
                applyTextScaling: true,
                Icons.equalizer_rounded,
                color: colorScheme.onSecondaryContainer,
              ),
              Text(
                tr('common.widgets.pendant_avatar.text_6c50a852'),
                style: TextStyle(
                  height: 1,
                  fontSize: fontSize,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(BuildContext context, ColorScheme colorScheme) {
    final child = switch (badgeType) {
      .vip => SvgPicture.asset(
        Assets.vipIcon,
        width: badgeSize,
        height: badgeSize,
        semanticsLabel: badgeType.desc,
      ),
      _ => Icon(
        Icons.offline_bolt,
        color: badgeType.color,
        size: badgeSize,
        semanticLabel: badgeType.desc,
      ),
    };
    return Positioned(
      right: 0.0,
      bottom: 0.0,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colorScheme.surface,
          ),
          child: child,
        ),
      ),
    );
  }
}
