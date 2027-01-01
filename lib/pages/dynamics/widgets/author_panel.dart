import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/translucent_row.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/dynamics/data/feed_session.dart';
import 'package:pilinarafuture/features/dynamics/presentation/visibility.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/setting/dynamics_setting.dart';
import 'package:pilinarafuture/pages/share/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/color_utils.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/share_utils.dart';

class AuthorPanel extends StatelessWidget {
  final DynamicItemModel item;
  final bool isSave;
  final void Function(BuildContext, DynamicItemModel) onSave;
  final bool isDetail;
  final ValueChanged<Object>? onRemove;
  final void Function(bool isTop, Object dynId)? onSetTop;
  final VoidCallback? onBlock;
  final Future<LoadingState> Function(bool isPrivate, Object dynId)?
  onSetPubSetting;
  final VoidCallback? onEdit;
  final ValueChanged<int>? onSetReplySubject;

  const AuthorPanel({
    super.key,
    required this.item,
    required this.onSave,
    this.isDetail = false,
    this.onRemove,
    this.isSave = false,
    this.onSetTop,
    this.onBlock,
    this.onSetPubSetting,
    this.onEdit,
    this.onSetReplySubject,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final moduleAuthor = item.modules.moduleAuthor!;
    final pubTime = moduleAuthor.pubTs != null
        ? isSave
              ? DateFormatUtils.format(
                  moduleAuthor.pubTs,
                  format: DateFormatUtils.longFormatDs,
                )
              : DateFormatUtils.dateFormat(moduleAuthor.pubTs)
        : moduleAuthor.pubTime;
    Widget? pubTs;
    if (pubTime != null) {
      pubTs = Text(
        '$pubTime${moduleAuthor.pubAction != null ? ' ${moduleAuthor.pubAction}' : ''}',
        style: TextStyle(
          color: theme.colorScheme.outline,
          fontSize: theme.textTheme.labelSmall!.fontSize,
        ),
      );
      if (moduleAuthor.badgeText case final badgeText?) {
        pubTs = Row(
          mainAxisSize: .min,
          spacing: 5,
          children: [
            pubTs,
            Text(
              badgeText,
              style: TextStyle(
                color: theme.colorScheme.secondary,
                fontSize: theme.textTheme.labelSmall!.fontSize,
              ),
            ),
          ],
        );
      }
    }
    final children = [
      PendantAvatar(
        mid: moduleAuthor.mid,
        size: 40,
        moduleAuthor.face,
        pendantImage: moduleAuthor.pendant?.image,
      ),
      Flexible(
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text.rich(
              maxLines: 1,
              overflow: .ellipsis,
              TextSpan(
                children: [
                  TextSpan(
                    text: remarkedName(moduleAuthor.mid, moduleAuthor.name!),
                    style: TextStyle(
                      color:
                          moduleAuthor.vip != null &&
                              moduleAuthor.vip!.status > 0 &&
                              moduleAuthor.vip!.type == 2
                          ? theme.colorScheme.vipColor
                          : theme.colorScheme.onSurface,
                      fontSize: theme.textTheme.titleSmall!.fontSize,
                    ),
                  ),
                  if (!replaceNames && remarkOf(moduleAuthor.mid) != null)
                    TextSpan(
                      text: '（${remarkOf(moduleAuthor.mid)}）',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize:
                            (theme.textTheme.titleSmall!.fontSize ?? 14) - 1,
                      ),
                    ),
                ],
              ),
            ),
            ?pubTs,
          ],
        ),
      ),
    ];
    Widget header;
    if (moduleAuthor.type == 'AUTHOR_TYPE_NORMAL') {
      header = PressTarget(
        onTap: () => {feedBack(), nav.space(moduleAuthor.mid)},
        child: TranslucentRow(spacing: 10, extraWidth: 50, children: children),
      );
    } else {
      header = Row(spacing: 10, children: children);
    }
    Widget? moreBtn = isSave
        ? null
        : SizedBox(
            width: 32,
            height: 32,
            child: IconButton(
              tooltip: tr(
                'pages.dynamics.widgets.author_panel.tooltip_38844b13',
              ),
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(EdgeInsets.zero),
              ),
              onPressed: () => morePanel(context),
              icon: const Icon(Icons.more_vert_outlined, size: 18),
            ),
          );
    final moduleTagText = !isDetail ? item.modules.moduleTag?.text : null;
    if (moduleTagText != null) {
      header = Row(
        children: [
          Expanded(child: header),
          Container(
            padding: const .symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: const .all(.circular(4)),
              border: .all(width: 1.25, color: theme.colorScheme.primary),
            ),
            child: Text(
              moduleTagText,
              style: TextStyle(
                height: 1,
                fontSize: 12,
                color: theme.colorScheme.primary,
              ),
              strutStyle: const StrutStyle(height: 1, leading: 0, fontSize: 12),
            ),
          ),
          ?moreBtn,
        ],
      );
    } else if (PendantAvatar.showDecorate && moduleAuthor.decorate != null) {
      const height = 32.0;
      header = Stack(
        clipBehavior: .none,
        children: [
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: CachedNetworkImage(
                height: height,
                memCacheHeight: height.cacheSize(context),
                imageUrl: safeThumbnailUrl(
                  moduleAuthor.decorate!.cardUrl,
                ),
                placeholder: (_, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          if (moduleAuthor.decorate!.fan?.numStr?.isNotEmpty == true)
            Positioned(
              top: 0,
              bottom: 0,
              right: height,
              child: Center(
                child: Text(
                  moduleAuthor.decorate!.fan!.numStr!.toString(),
                  style: TextStyle(
                    height: 1,
                    fontSize: 11,
                    fontFamily: Assets.digitalNum,
                    color: ColourUtils.parseColor(
                      moduleAuthor.decorate!.fan!.color!,
                    ),
                  ),
                ),
              ),
            ),
          Padding(padding: const .only(right: 80), child: header),
        ],
      );
      if (moreBtn != null) {
        header = Row(
          children: [
            Expanded(child: header),
            moreBtn,
          ],
        );
      }
    } else if (moreBtn != null) {
      header = Row(
        children: [
          Expanded(child: header),
          moreBtn,
        ],
      );
    }
    return header;
  }

  void morePanel(BuildContext context) {
    String? bvid;
    try {
      String? getBvid(String? type, DynamicMajorModel? major) => switch (type) {
        'DYNAMIC_TYPE_AV' => major?.archive?.bvid,
        'DYNAMIC_TYPE_UGC_SEASON' => major?.ugcSeason?.bvid,
        _ => null,
      };
      bvid = getBvid(item.type, item.modules.moduleDynamic?.major);
      if (bvid == null && item.orig != null) {
        bvid = getBvid(
          item.orig!.type,
          item.orig!.modules.moduleDynamic?.major,
        );
      }
    } catch (_) {}
    final commentType = item.basic!.commentType;

    showAppSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context1) {
        final theme = Theme.of(context);
        final moduleAuthor = item.modules.moduleAuthor!;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context1).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => finishRoute(context1),
                borderRadius: Style.bottomSheetRadius,
                child: SizedBox(
                  height: 35,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 3,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outline,
                        borderRadius: const .all(.circular(1.5)),
                      ),
                    ),
                  ),
                ),
              ),
              if (bvid != null)
                ListTile(
                  onTap: () {
                    finishRoute(context1);
                    addToWatchLater(bvid: bvid);
                  },
                  minLeadingWidth: 0,
                  leading: const Icon(Icons.watch_later_outlined, size: 19),
                  title: Text(
                    tr('pages.dynamics.widgets.author_panel.text_5d2cb017'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ListTile(
                onTap: () {
                  if (finishRoute(context1)) onSave(context, item);
                },
                minLeadingWidth: 0,
                leading: const Icon(Icons.save_alt, size: 19),
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_64508ac5'),
                  style: theme.textTheme.titleSmall!,
                ),
              ),
              ListTile(
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_efeb6f6b'),
                  style: theme.textTheme.titleSmall,
                ),
                leading: const Icon(Icons.share_outlined, size: 19),
                onTap: () {
                  finishRoute(context1);
                  ShareUtils.shareText(
                    '${HttpString.opusBaseUrl}/${item.idStr}',
                  );
                },
                minLeadingWidth: 0,
              ),
              if (BiliUtils.isDynOrArticle(commentType) &&
                  item.modules.moduleDynamic?.major?.blocked == null)
                ListTile(
                  title: Text(
                    tr('pages.dynamics.widgets.author_panel.text_49a4223a'),
                    style: theme.textTheme.titleSmall,
                  ),
                  leading: const Icon(Icons.forward_to_inbox, size: 19),
                  onTap: () {
                    finishRoute(context1);
                    try {
                      final isDyn = commentType == 17;
                      final id = isDyn ? item.idStr : item.basic!.ridStr!;
                      final source = switch (commentType) {
                        11 => 2,
                        12 => 6,
                        17 => 11,
                        _ => throw UnsupportedError(commentType.toString()),
                      };
                      final moduleDynamic = item.modules.moduleDynamic!;
                      final title =
                          moduleDynamic.desc?.text ??
                          moduleDynamic.major!.opus!.summary!.text!;
                      final thumb = isDyn
                          ? moduleAuthor.face
                          : moduleDynamic.major?.opus?.pics?.firstOrNull?.url;
                      showPrivateShare(
                        context,
                        content: {
                          "id": id,
                          "title": title,
                          "headline": "",
                          "source": source,
                          if (thumb?.isNotEmpty == true) "thumb": thumb,
                          "author": moduleAuthor.name,
                          "author_id": moduleAuthor.mid.toString(),
                        },
                      );
                    } catch (e) {
                      SmartDialog.showToast(e.toString());
                    }
                  },
                  minLeadingWidth: 0,
                ),
              ListTile(
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_227a2135', [
                    moduleAuthor.name,
                  ]),
                  style: theme.textTheme.titleSmall,
                ),
                leading: const Icon(Icons.visibility_off_outlined, size: 19),
                onTap: () {
                  if (!finishRoute(context1)) return;
                  final mid = moduleAuthor.mid;
                  if (mid == null || mid <= 0) return;
                  activeFeed.hide(mid, temporary: true);
                  onBlock?.call();
                  SmartDialog.showToast(
                    tr(
                      'pages.dynamics.widgets.author_panel.showtoast_a3ea7ef7',
                      [moduleAuthor.name, mid],
                    ),
                  );
                },
                minLeadingWidth: 0,
              ),
              ListTile(
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_11f99d7f', [
                    moduleAuthor.name,
                  ]),
                  style: theme.textTheme.titleSmall,
                ),
                leading: const Icon(Icons.block_outlined, size: 19),
                onTap: () async {
                  if (!finishRoute(context1)) return;
                  final mid = moduleAuthor.mid;
                  if (mid == null || mid <= 0) return;
                  final feed = activeFeed;
                  if (!await saveLocalChange(() => people.hideDynamics(mid)) ||
                      !feed.current) {
                    return;
                  }
                  feed.hide(mid, temporary: false);
                  onBlock?.call();
                  SmartDialog.showToast(
                    tr(
                      'pages.dynamics.widgets.author_panel.showtoast_f194a1dd',
                      [moduleAuthor.name, mid],
                    ),
                  );
                },
                minLeadingWidth: 0,
              ),
              ListTile(
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_e6c9fda6'),
                  style: theme.textTheme.titleSmall,
                ),
                leading: const Icon(Icons.filter_alt_outlined, size: 19),
                onTap: () {
                  finishRoute(context1);
                  openPage<void>(
                    context,
                    (_) => const DynamicsSetting(autoOpenKeywordFilter: true),
                  );
                },
                minLeadingWidth: 0,
              ),
              ListTile(
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_1c2641d2', [
                    moduleAuthor.name,
                  ]),
                  style: theme.textTheme.titleSmall,
                ),
                leading: const Icon(Icons.person_add_alt_1_outlined, size: 19),
                onTap: () async {
                  if (!finishRoute(context1)) return;
                  final mid = moduleAuthor.mid;
                  if (mid == null || mid <= 0) return;
                  final feed = activeFeed;
                  if (!await saveLocalChange(
                        () => people.allow(
                          mid: mid,
                          name: moduleAuthor.name ?? '',
                        ),
                      ) ||
                      !feed.current) {
                    return;
                  }
                  feed.allow(mid);
                  SmartDialog.showToast(
                    tr(
                      'pages.dynamics.widgets.author_panel.showtoast_4aaf542a',
                      [moduleAuthor.name, mid],
                    ),
                  );
                },
                minLeadingWidth: 0,
              ),

              if (kDebugMode ||
                  moduleAuthor.mid == activeAccounts.main.mid) ...[
                ListTile(
                  onTap: () {
                    finishRoute(context1);
                    checkPostVisibility(
                      Navigator.of(context),
                      id: item.idStr,
                      manual: true,
                    );
                  },
                  minLeadingWidth: 0,
                  leading: const Icon(CustomIcons.shield_published, size: 19),
                  title: Text(
                    tr('pages.dynamics.widgets.author_panel.text_24be15fe'),
                    style: theme.textTheme.titleSmall!,
                  ),
                ),
                if (onSetTop != null)
                  ListTile(
                    onTap: () {
                      finishRoute(context1);
                      onSetTop!(moduleAuthor.isTop ?? false, item.idStr);
                    },
                    minLeadingWidth: 0,
                    leading: const Icon(Icons.vertical_align_top, size: 19),
                    title: Text(
                      moduleAuthor.isTop == true
                          ? tr('action.unpin')
                          : tr('action.pin'),
                      style: theme.textTheme.titleSmall!,
                    ),
                  ),
                if (onSetReplySubject != null)
                  ListTile(
                    onTap: () async {
                      finishRoute(context1);
                      final res = await ReplyHttp.replyInteraction(
                        oid: item.basic!.commentIdStr!,
                        type: commentType!,
                      );
                      if (res case Success(:final response)) {
                        if (context.mounted) {
                          showAppDialog(
                            context: context,
                            builder: (context) {
                              final selection = response.upReplySelection;
                              final enableSelection = selection.status == 1;

                              final reply = response.upReply;
                              final enableReply = reply.status == 1;

                              return SimpleDialog(
                                clipBehavior: .hardEdge,
                                contentPadding: const .symmetric(vertical: 12),
                                children: [
                                  ListTile(
                                    dense: true,
                                    enabled: selection.canModify,
                                    title: Text(
                                      tr(
                                        'pages.dynamics.widgets.author_panel.text_df5d5653',
                                        [
                                          enableSelection
                                              ? tr(
                                                  'pages.dynamics.widgets.author_panel.argument_ca4d973c',
                                                )
                                              : tr(
                                                  'pages.dynamics.widgets.author_panel.argument_8da97ddd',
                                                ),
                                        ],
                                      ),
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    onTap: () {
                                      finishRoute(context);
                                      onSetReplySubject!(
                                        enableSelection ? 2 : 1,
                                      );
                                    },
                                  ),
                                  ListTile(
                                    dense: true,
                                    enabled: reply.canModify,
                                    title: Text(
                                      tr(
                                        'pages.dynamics.widgets.author_panel.text_5bb46280',
                                        [
                                          enableReply
                                              ? tr(
                                                  'pages.dynamics.widgets.author_panel.argument_3fd47edc',
                                                )
                                              : tr(
                                                  'pages.dynamics.widgets.author_panel.argument_e0534b8a',
                                                ),
                                        ],
                                      ),
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    onTap: () {
                                      finishRoute(context);
                                      onSetReplySubject!(enableReply ? 3 : 4);
                                    },
                                  ),
                                ],
                              );
                            },
                          );
                        }
                      } else {
                        res.toast();
                      }
                    },
                    minLeadingWidth: 0,
                    leading: const Icon(
                      Icons.mark_unread_chat_alt_outlined,
                      size: 19,
                    ),
                    title: Text(
                      tr('pages.dynamics.widgets.author_panel.text_ca39bf79'),
                      style: theme.textTheme.titleSmall!,
                    ),
                  ),
                if (onSetPubSetting != null)
                  ListTile(
                    onTap: () {
                      finishRoute(context1);

                      final isPrivate = moduleAuthor.badgeText != null;
                      Future<void> onTap() async {
                        finishRoute(context1);
                        if ((await onSetPubSetting!(
                          isPrivate,
                          item.idStr,
                        )).isSuccess) {
                          if (context.mounted) {
                            (context as Element).markNeedsBuild();
                          }
                        }
                      }

                      showAppDialog(
                        context: context,
                        builder: (context) => SimpleDialog(
                          clipBehavior: Clip.hardEdge,
                          contentPadding: const .symmetric(vertical: 12),
                          children: [
                            ListTile(
                              dense: true,
                              enabled: isPrivate,
                              title: Text(
                                tr(
                                  'pages.dynamics.widgets.author_panel.text_4ea27495',
                                ),
                                style: const TextStyle(fontSize: 14),
                              ),
                              onTap: onTap,
                            ),
                            ListTile(
                              dense: true,
                              enabled: !isPrivate,
                              title: Text(
                                tr(
                                  'pages.dynamics.widgets.author_panel.text_33c7823a',
                                ),
                                style: const TextStyle(fontSize: 14),
                              ),
                              onTap: onTap,
                            ),
                          ],
                        ),
                      );
                    },
                    minLeadingWidth: 0,
                    leading: const Icon(Icons.visibility, size: 19),
                    title: Text(
                      tr('pages.dynamics.widgets.author_panel.text_4aae96e0'),
                      style: theme.textTheme.titleSmall!,
                    ),
                  ),
                if (onEdit != null)
                  ListTile(
                    onTap: () {
                      finishRoute(context1);
                      onEdit!();
                    },
                    minLeadingWidth: 0,
                    leading: const Icon(Icons.edit_note, size: 19),
                    title: Text(
                      tr('pages.dynamics.widgets.author_panel.text_d7f953ad'),
                      style: theme.textTheme.titleSmall!,
                    ),
                  ),
                if (onRemove != null)
                  ListTile(
                    onTap: () {
                      finishRoute(context1);
                      showAppDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(
                            tr(
                              'pages.dynamics.widgets.author_panel.text_d0025cc9',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => finishRoute(context),
                              child: Text(
                                tr(
                                  'pages.dynamics.widgets.author_panel.text_2cd0f3be',
                                ),
                                style: TextStyle(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                finishRoute(context);
                                onRemove!(item.idStr);
                              },
                              child: Text(
                                tr(
                                  'pages.dynamics.widgets.author_panel.text_fac2a67a',
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    minLeadingWidth: 0,
                    leading: Icon(
                      Icons.delete_outline,
                      color: theme.colorScheme.error,
                      size: 19,
                    ),
                    title: Text(
                      tr('pages.dynamics.widgets.author_panel.text_2f9daa82'),
                      style: theme.textTheme.titleSmall!.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
              ],
              if (!activeAccounts.main.isLogin)
                ListTile(
                  title: Text(
                    tr('pages.dynamics.widgets.author_panel.text_5e2a9472'),
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.error,
                    ),
                  ),
                  leading: Icon(
                    Icons.error_outline_outlined,
                    size: 19,
                    color: theme.colorScheme.error,
                  ),
                  onTap: () {
                    finishRoute(context1);
                    people.block(moduleAuthor.mid!);
                    SmartDialog.showToast(
                      tr(
                        'pages.dynamics.widgets.author_panel.showtoast_e04041df',
                      ),
                    );
                  },
                  minLeadingWidth: 0,
                )
              else
                ListTile(
                  title: Text(
                    tr('pages.dynamics.widgets.author_panel.text_d2433b5a'),
                    style: theme.textTheme.titleSmall!.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  leading: Icon(
                    Icons.error_outline_outlined,
                    size: 19,
                    color: theme.colorScheme.error,
                  ),
                  onTap: () {
                    finishRoute(context1);
                    autoWrapReportDialog(
                      context,
                      mid: () => moduleAuthor.mid!,
                      ReportOptions.dynamicReport,
                      (reasonType, reasonDesc, banUid) {
                        if (banUid) {
                          activeRelationships.change(moduleAuthor.mid!, .block);
                        }
                        return UserHttp.dynamicReport(
                          mid: moduleAuthor.mid!,
                          dynId: item.idStr,
                          reasonType: reasonType,
                          reasonDesc: reasonDesc,
                        );
                      },
                    );
                  },
                  minLeadingWidth: 0,
                ),
              const Divider(thickness: 0.1, height: 1),
              ListTile(
                onTap: () => finishRoute(context1),
                minLeadingWidth: 0,
                dense: true,
                title: Text(
                  tr('pages.dynamics.widgets.author_panel.text_2cd0f3be'),
                  style: TextStyle(color: theme.colorScheme.outline),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
