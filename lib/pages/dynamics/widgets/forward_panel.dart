import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/features/dynamics/domain/media.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/module_panel.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

Widget forwardPanel(
  BuildContext context, {
  required ThemeData theme,
  required DynamicItemModel? orig,
  required bool isSave,
  required List<Widget> Function(DynamicItemModel) body,
}) {
  final major = orig?.modules.moduleDynamic?.major;
  final unavailable =
      orig == null ||
      major?.type == 'MAJOR_TYPE_NONE' ||
      orig.type == 'DYNAMIC_TYPE_NONE';
  Widget child;
  if (unavailable) {
    child = noneWidget(theme, major?.none?.tips);
  } else {
    child = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (orig.modules.moduleAuthor case final author?) ...[
          _forwardAuthor(theme: theme, moduleAuthor: author, isSave: isSave),
          const SizedBox(height: 5),
        ],
        ...body(orig),
      ],
    );
  }

  child = Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
    color: theme.dividerColor.withValues(alpha: 0.08),
    child: child,
  );

  if (unavailable) return child;
  final cover = orig.postCover;
  final showMore = cover == null
      ? null
      : () => imageSaveDialog(
          context,
          title: cover.title,
          cover: cover.url,
          bvid: cover.bvid,
        );

  final flight = VideoCardFlight(context, 'dynamic/${orig.idStr}');
  return InkWell(
    onTap: flight.tap(() => openDynamic(orig)),
    onLongPress: showMore,
    onSecondaryTap: PlatformUtils.isMobile ? null : showMore,
    child: child,
  );
}

Widget _forwardAuthor({
  required ThemeData theme,
  required ModuleAuthorModel moduleAuthor,
  required bool isSave,
}) {
  final isNormalAuth = moduleAuthor.type == 'AUTHOR_TYPE_NORMAL';
  final when = moduleAuthor.pubTs == null
      ? moduleAuthor.pubTime
      : isSave
      ? DateFormatUtils.format(
          moduleAuthor.pubTs,
          format: DateFormatUtils.longFormatDs,
        )
      : DateFormatUtils.dateFormat(moduleAuthor.pubTs);
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: PressTarget(
          onTap: isNormalAuth && moduleAuthor.mid != null
              ? () => nav.space(moduleAuthor.mid)
              : null,
          child: Text(
            (isNormalAuth ? '@' : '') + (moduleAuthor.name ?? ''),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: theme.colorScheme.primary),
          ),
        ),
      ),
      if (when != null && when.isNotEmpty) ...[
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            when,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.colorScheme.outline,
              fontSize: theme.textTheme.labelSmall!.fontSize,
            ),
          ),
        ),
      ],
    ],
  );
}
