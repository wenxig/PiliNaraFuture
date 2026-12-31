import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';

enum UgcActionType {
  like(
    FontAwesomeIcons.thumbsUp,
    FontAwesomeIcons.solidThumbsUp,
    'pages.video.introduction.ugc.view.semanticslabel_aced5d7f',
  ),
  coin(
    FontAwesomeIcons.b,
    FontAwesomeIcons.b,
    'pages.video.introduction.ugc.view.semanticslabel_9e7e005e',
  ),
  favorite(
    FontAwesomeIcons.star,
    FontAwesomeIcons.solidStar,
    'pages.video.introduction.ugc.view.semanticslabel_60a53514',
  );

  const UgcActionType(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class UgcAction extends StatelessWidget {
  const UgcAction({
    super.key,
    required this.type,
    required this.intro,
    this.count,
    this.overlay = false,
  });

  final UgcActionType type;
  final UgcIntroController intro;
  final ValueGetter<String?>? count;
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final label = tr(type.label);
    return SignalBuilder(
      builder: (_) => ActionItem(
        overlay: overlay,
        iconSize: overlay ? 26 : null,
        animation: intro.tripleAnimation,
        icon: Icon(type.icon),
        selectIcon: Icon(type.selectedIcon),
        selectStatus: switch (type) {
          .like => intro.hasLike.value,
          .coin => intro.hasCoin,
          .favorite => intro.hasFav.value,
        },
        semanticsLabel: label,
        text: overlay ? label : count?.call(),
        onStartTriple: type == .like ? intro.onStartTriple : null,
        onCancelTriple: type == .like ? intro.onCancelTriple : null,
        onTap: switch (type) {
          .like => null,
          .coin => () => intro.actionCoinVideo(context),
          .favorite => () => intro.showFavBottomSheet(context),
        },
        onLongPress: type == .favorite
            ? () => intro.showFavBottomSheet(context, isLongPress: true)
            : null,
      ),
    );
  }
}
