import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/avatars.dart';
import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/domain/media.dart';
import 'package:pilinarafuture/features/dynamics/domain/share.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/features/sharing/presentation/poster.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/action_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/author_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/dyn_content.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/interaction.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';

class DynamicPanel extends LinkedContent {
  final DynamicItemModel item;
  final bool isDetail;
  final ValueChanged<Object>? onRemove;
  final bool isSave;
  final void Function(bool isTop, Object dynId)? onSetTop;
  final VoidCallback? onBlock;
  final VoidCallback? onUnfold;
  final bool isDetailPortraitW;
  final Future<LoadingState<void>> Function(bool isPrivate, Object dynId)?
  onSetPubSetting;
  final VoidCallback? onEdit;
  final ValueChanged<int>? onSetReplySubject;
  final ValueChanged<DynamicItemModel>? onUpdate;

  const DynamicPanel({
    super.key,
    required this.item,
    this.isDetail = false,
    this.onRemove,
    this.isSave = false,
    this.onSetTop,
    this.onBlock,
    this.onUnfold,
    this.isDetailPortraitW = true,
    this.onSetPubSetting,
    this.onEdit,
    this.onSetReplySubject,
    this.onUpdate,
  });

  static void showPoster(BuildContext context, DynamicItemModel item) {
    final target = DynamicShare.from(item);
    SharePoster(
      uri: target.url,
      playable: target.playable,
      label: target.badge ?? tr(target.label),
      child: DynamicPanel(item: item, isDetail: true, isSave: true),
    ).show(context);
  }

  @override
  Object get linkOwner => item;

  @override
  Widget buildContent(BuildContext context, TextLinks links) {
    if (item.visible == false) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final authorWidget = AuthorPanel(
      onSave: DynamicPanel.showPoster,
      item: item,
      isDetail: isDetail,
      onRemove: onRemove,
      isSave: isSave,
      onSetTop: onSetTop,
      onBlock: onBlock,
      onSetPubSetting: onSetPubSetting,
      onEdit: onEdit,
      onSetReplySubject: onSetReplySubject,
    );

    void showMore() => _imageSaveDialog(context, authorWidget.morePanel);

    final flight = VideoCardFlight(context, 'dynamic/${item.idStr}');
    final child = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: flight.tap(
          isDetail &&
                  !const {
                    'DYNAMIC_TYPE_AV',
                    'DYNAMIC_TYPE_UGC_SEASON',
                    'DYNAMIC_TYPE_PGC_UNION',
                    'DYNAMIC_TYPE_PGC',
                    'DYNAMIC_TYPE_LIVE',
                    'DYNAMIC_TYPE_LIVE_RCMD',
                    'DYNAMIC_TYPE_MEDIALIST',
                    'DYNAMIC_TYPE_COURSES_SEASON',
                  }.contains(item.type)
              ? null
              : () => openDynamic(item, onUpdate: onUpdate),
        ),
        onLongPress: showMore,
        onSecondaryTap: PlatformUtils.isMobile ? null : showMore,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: authorWidget,
            ),
            if (item.modules.moduleDispute case final moduleDispute?
                when prefs.read(K.showDynDispute))
              _buildDispute(theme, moduleDispute),
            ...dynContent(
              context,
              links: links,
              theme: theme,
              isSave: isSave,
              isDetail: isDetail,
              item: item,
              floor: 1,
            ),
            const SizedBox(height: 2),
            if (!isDetail) ...[
              if (item.modules.moduleInteraction
                  case ModuleInteraction(
                    :final items,
                  )
                  when prefs.read(K.showDynInteraction))
                if (items != null && items.isNotEmpty)
                  dynInteraction(
                    links: links,
                    theme: theme,
                    items: items,
                    aid: item.type == 'DYNAMIC_TYPE_AV'
                        ? item.modules.moduleDynamic?.major?.archive?.aid ??
                              item.basic?.replyInfo?.oid
                        : null,
                  ),
              ActionPanel(item: item),
              if (item.modules.moduleFold case final moduleFold?) ...[
                Divider(
                  height: 1,
                  color: theme.dividerColor.withValues(alpha: 0.1),
                ),
                _buildFoldItem(theme, moduleFold),
              ],
            ] else if (!isSave)
              const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (isSave || (isDetail && !isDetailPortraitW)) {
      return child;
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 8,
            color: theme.dividerColor.withValues(alpha: 0.05),
          ),
        ),
      ),
      child: Padding(padding: const EdgeInsets.only(bottom: 8), child: child),
    );
  }

  void _imageSaveDialog(
    BuildContext context,
    ValueChanged<BuildContext> morePanel,
  ) {
    final cover = item.postCover;
    if (cover == null) {
      morePanel(context);
      return;
    }
    imageSaveDialog(
      context,
      title: cover.title,
      cover: cover.url,
      bvid: cover.bvid,
    );
  }

  Widget _buildFoldItem(ThemeData theme, ModuleFold moduleFold) {
    Widget child = Text.rich(
      textAlign: TextAlign.center,
      style: TextStyle(
        height: 1,
        fontSize: 13,
        color: theme.colorScheme.outline,
      ),
      strutStyle: const StrutStyle(height: 1, leading: 0, fontSize: 13),
      TextSpan(
        children: [
          TextSpan(
            text:
                moduleFold.statement ??
                tr('pages.dynamics.widgets.dynamic_panel.text_00bd3960'),
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(
              size: 19,
              Icons.keyboard_arrow_down,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
    final users = moduleFold.users;
    if (users != null && users.isNotEmpty) {
      child = Row(
        spacing: 5,
        mainAxisAlignment: .center,
        children: [
          avatars(colorScheme: theme.colorScheme, users: users),
          child,
        ],
      );
    }
    return InkWell(
      onTap: onUnfold,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: child,
      ),
    );
  }

  Widget _buildDispute(ThemeData theme, ModuleDispute moduleDispute) {
    final child = Container(
      width: .infinity,
      margin: const .fromLTRB(12, 2, 12, 6),
      padding: const .symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(
          alpha: theme.isLight ? 0.5 : 0.7,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(6)),
      ),
      child: Text.rich(
        style: TextStyle(
          height: 1,
          fontSize: 13,
          color: theme.colorScheme.onSecondaryContainer,
        ),
        strutStyle: const StrutStyle(leading: 0, height: 1, fontSize: 13),
        TextSpan(
          children: [
            WidgetSpan(
              alignment: .middle,
              child: Padding(
                padding: const .only(right: 4),
                child: Icon(
                  size: 15,
                  Icons.warning_rounded,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            TextSpan(text: moduleDispute.title),
          ],
        ),
      ),
    );
    if (moduleDispute.jumpUrl?.isNotEmpty == true) {
      return PressTarget(
        onTap: () => openLink(moduleDispute.jumpUrl!),
        child: child,
      );
    }
    return child;
  }
}
