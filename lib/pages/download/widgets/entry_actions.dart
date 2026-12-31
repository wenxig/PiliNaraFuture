import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

extension DownloadEntryActions on BiliDownloadEntryInfo {
  Widget get qaBadge => PBadge(
    text: videoQuality != null
        ? VideoQuality.safeFromCode(videoQuality!)?.shortDesc ??
              qualityPithyDescription
        : qualityPithyDescription,
    right: 6.0,
    top: 6.0,
    type: .gray,
  );

  /// 条目菜单；[extraItemsBuilder] 让分组卡片追加自己的动作（导出整组、加入
  /// 文件夹），模型本身不认识文件夹与导出流程。
  Widget moreBtn(
    ColorScheme colorScheme, {
    List<PopupMenuEntry<void>> Function(BuildContext context)?
    extraItemsBuilder,
  }) => SizedBox(
    width: 29,
    height: 29,
    child: Builder(
      builder: (context) => IconButton(
        constraints: const BoxConstraints.tightFor(width: 29, height: 29),
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.more_vert_outlined,
          color: colorScheme.outline,
          size: 18,
        ),
        onPressed: () {
          showStaticPositionMenu<void>(
            context: context,
            items: [
              CustomPopupMenuItem<void>(
                height: 38,
                child: Text(
                  tr(
                    'models_new.download.bili_download_entry_info.text_c25d74d1',
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
                onTap: () {
                  if (ep case final ep?) {
                    if (ep.from == VideoType.pugv.name) {
                      openSeries(
                        course: true,
                        seasonId: seasonId,
                        epId: ep.episodeId,
                      );
                    } else {
                      openSeries(seasonId: seasonId, epId: ep.episodeId);
                    }
                    return;
                  }
                  openVideo(
                    aid: avid,
                    bvid: bvid,
                    cid: cid,
                    epId: ep?.episodeId,
                    title: title,
                    cover: cover,
                    isVertical: pageData?.isVertical ?? false,
                  );
                },
              ),
              if (PlatformUtils.isDesktop)
                CustomPopupMenuItem<void>(
                  height: 38,
                  child: Text(
                    tr(
                      'models_new.download.bili_download_entry_info.text_51541381',
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                  onTap: () => PathUtils.openDir(entryDirPath),
                )
              else
                CustomPopupMenuItem<void>(
                  height: 38,
                  child: Text(
                    tr(
                      'models_new.download.bili_download_entry_info.text_40a9e8d2',
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                  onTap: () => Utils.copyText(entryDirPath),
                ),
              if (ownerId case final mid?)
                CustomPopupMenuItem<void>(
                  height: 38,
                  child: Text(
                    tr(
                      'models_new.download.bili_download_entry_info.text_18be04d6',
                      [
                        ownerName != null
                            ? '：$ownerName'
                            : tr(
                                'models_new.download.bili_download_entry_info.argument_ce980cbc',
                              ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                  onTap: () => nav.space(mid),
                ),
              ...?extraItemsBuilder?.call(context),
            ],
          );
        },
      ),
    ),
  );
}

extension DownloadStatusLabel on DownloadStatus {
  String get message => tr(localeKey);
}
