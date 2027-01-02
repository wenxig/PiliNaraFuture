import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/compact_action.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/presentation/anonymity.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/features/video/presentation/summary.dart';
import 'package:pilinarafuture/features/video/presentation/summary_panel.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class _VideoCustomAction {
  final String title;
  final Widget icon;
  final VoidCallback onTap;
  const _VideoCustomAction(this.title, this.icon, this.onTap);
}

class _DialogChipAction {
  final String label;
  final ValueChanged<BuildContext> onPressed;
  const _DialogChipAction({required this.label, required this.onPressed});
}

class _DialogSection {
  final String? title;
  final List<_DialogChipAction> actions;
  const _DialogSection({this.title, required this.actions});
}

class VideoPopupMenu extends StatelessWidget {
  final double? iconSize;
  final double menuItemHeight;
  final BaseSimpleVideoItemModel videoItem;
  final VoidCallback? onRemove;

  const VideoPopupMenu({
    super.key,
    required this.iconSize,
    required this.videoItem,
    this.onRemove,
    this.menuItemHeight = 45,
  });

  Future<void> _addBlockedUser() async {
    final mid = videoItem.owner.mid;
    if (mid == null) {
      SmartDialog.showToast(
        tr('common.widgets.video_popup_menu.showtoast_46f68baf'),
      );
      return;
    }
    final name = videoItem.owner.name ?? 'UID:$mid';
    if (!await saveLocalChange(() => people.hideRecommendations(mid, name))) {
      return;
    }
    SmartDialog.showToast(
      tr('common.widgets.video_popup_menu.showtoast_76517493', [name, mid]),
    );
    onRemove?.call();
  }

  Future<void> _addWhitelistedUser() async {
    final mid = videoItem.owner.mid;
    if (mid == null) {
      SmartDialog.showToast(
        tr('common.widgets.video_popup_menu.showtoast_46f68baf'),
      );
      return;
    }
    final name = videoItem.owner.name ?? 'UID:$mid';
    if (!await saveLocalChange(() => people.allow(mid: mid, name: name))) {
      return;
    }
    SmartDialog.showToast(
      tr('common.widgets.video_popup_menu.showtoast_4aaf542a', [name, mid]),
    );
  }

  Future<void> _appendKeyword({
    required TextKey key,
    required String value,
    required String successMsg,
  }) async {
    final keyword = value.trim();
    if (keyword.isEmpty) {
      SmartDialog.showToast(
        tr('common.widgets.video_popup_menu.showtoast_5ad4a408'),
      );
      return;
    }
    var added = false;
    if (!await saveLocalChange(() async {
      added = await discoveryPreferences.appendLiteral(key, keyword);
    })) {
      return;
    }
    if (added) {
      SmartDialog.showToast(successMsg);
      onRemove?.call();
      return;
    }
    SmartDialog.showToast(
      tr('common.widgets.video_popup_menu.showtoast_84db912f'),
    );
    onRemove?.call();
  }

  String? _getZoneName() {
    if (videoItem case HotVideoItemModel(:final tname)) {
      return tname;
    }
    if (videoItem case RcmdVideoItemAppModel(:final tname)) {
      return tname;
    }
    return null;
  }

  Widget _buildDialogChip(BuildContext context, _DialogChipAction action) {
    final colorScheme = Theme.of(context).colorScheme;
    const radius = BorderRadius.all(Radius.circular(6));
    return Material(
      color: colorScheme.onInverseSurface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => action.onPressed(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          child: Text(
            action.label,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }

  void _showReasonDialog({
    required BuildContext context,
    required String title,
    required List<_DialogSection> sections,
    required String actionLabel,
    ValueChanged<BuildContext>? action,
  }) {
    showAppDialog<void>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < sections.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  if (sections[i].title != null) ...[
                    Text(
                      sections[i].title!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: sections[i].actions
                        .map((action) => _buildDialogChip(context, action))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (action == null) {
                  dismissRoute(context);
                } else {
                  action(context);
                }
              },
              child: Text(actionLabel),
            ),
          ],
        );
      },
    );
  }

  void _showLocalBlockDialog(BuildContext context) {
    final ownerName = videoItem.owner.name ?? '未知UP';
    final title = videoItem.title.trim();
    final zoneName = _getZoneName()?.trim();
    _showReasonDialog(
      context: context,
      title: tr('common.widgets.video_popup_menu.title_384a3e67'),
      sections: [
        _DialogSection(
          title: tr('common.widgets.video_popup_menu.title_d86c2110'),
          actions: [
            _DialogChipAction(
              label: tr('common.widgets.video_popup_menu.label_441efeee', [
                ownerName,
              ]),
              onPressed: (dialog) {
                if (!dismissRoute(dialog)) return;
                _addBlockedUser();
              },
            ),
            if (title.isNotEmpty)
              _DialogChipAction(
                label: tr('common.widgets.video_popup_menu.label_0c99c91b', [
                  title,
                ]),
                onPressed: (dialog) {
                  if (!dismissRoute(dialog)) return;
                  _appendKeyword(
                    key: K.banWordForRecommend,
                    value: title,
                    successMsg: tr(
                      'common.widgets.video_popup_menu.successmsg_1798fa8b',
                    ),
                  );
                },
              ),
            _DialogChipAction(
              label: zoneName?.isNotEmpty == true
                  ? tr('common.widgets.video_popup_menu.label_36097c88', [
                      zoneName,
                    ])
                  : tr('common.widgets.video_popup_menu.label_9d3a614f'),
              onPressed: (dialog) {
                if (zoneName?.isNotEmpty != true) {
                  SmartDialog.showToast(
                    tr('common.widgets.video_popup_menu.showtoast_9443aba2'),
                  );
                  return;
                }
                if (!dismissRoute(dialog)) return;
                _appendKeyword(
                  key: K.banWordForZone,
                  value: zoneName!,
                  successMsg: tr(
                    'common.widgets.video_popup_menu.successmsg_e73fa606',
                  ),
                );
              },
            ),
          ],
        ),
      ],
      actionLabel: tr('common.widgets.video_popup_menu.text_2cd0f3be'),
    );
  }

  void _showFeedDislikeDialog(BuildContext context) {
    final session = activeAccounts.roleRevision(.recommend);
    final revision = session.value;
    final account = activeAccounts.get(.recommend);
    if (account.accessKey?.isNotEmpty != true) {
      SmartDialog.showToast(
        account.isLogin
            ? tr('common.widgets.video_popup_menu.showtoast_4b746560')
            : tr('common.widgets.video_popup_menu.showtoast_14a2c5dc'),
      );
      return;
    }

    final item = videoItem;
    final appItem = item is RcmdVideoItemAppModel ? item : null;
    final goto = appItem == null ? 'av' : appItem.goto;
    int? id = appItem?.param;
    if (goto == 'av' && (id == null || id <= 0)) {
      if (item is BaseVideoItemModel) id = item.aid;
      final bv = item.bvid;
      if ((id == null || id <= 0) &&
          bv != null &&
          IdUtils.bvRegexExact.hasMatch(bv) &&
          bv.codeUnits.skip(3).every(IdUtils.invData.containsKey)) {
        id = IdUtils.bv2av(bv);
      }
    }
    if (id == null || id <= 0 || goto == null || goto.isEmpty) {
      SmartDialog.showToast(
        tr('common.widgets.video_popup_menu.showtoast_47573679'),
      );
      return;
    }
    final targetId = id;
    var reasons = appItem?.threePoint;
    if (reasons?.dislikeReasons?.isNotEmpty != true &&
        reasons?.feedbacks?.isNotEmpty != true) {
      if (goto != 'av') {
        SmartDialog.showToast(
          tr('common.widgets.video_popup_menu.showtoast_824bcb28'),
        );
        return;
      }
      reasons = ThreePoint.forArchive(
        ownerName: item.owner.name,
        zoneName: _getZoneName(),
      );
    }

    Future<void> submit(
      BuildContext dialog, {
      Reason? reason,
      bool feedback = false,
    }) async {
      if (!dismissRoute(dialog)) return;
      if (session.value != revision) {
        SmartDialog.showToast(tr('discovery.accountChanged'));
        return;
      }
      SmartDialog.showLoading<void>(
        msg: tr('common.widgets.video_popup_menu.msg_6b70462d'),
      );
      late final LoadingState<void> result;
      try {
        result = reason == null
            ? await VideoHttp.feedDislikeCancel(id: targetId, goto: goto)
            : await VideoHttp.feedDislike(
                id: targetId,
                goto: goto,
                reasonId: feedback ? null : reason.id,
                feedbackId: feedback ? reason.id : null,
              );
      } catch (error) {
        SmartDialog.showToast(
          tr('common.widgets.video_popup_menu.showtoast_812e6a33', [error]),
        );
        return;
      } finally {
        SmartDialog.dismiss<void>(status: SmartStatus.loading);
      }
      if (session.value != revision) return;
      if (result.isSuccess) {
        SmartDialog.showToast(
          reason == null
              ? tr('common.widgets.video_popup_menu.showtoast_7a61462d')
              : reason.toast ??
                    tr('common.widgets.video_popup_menu.showtoast_9b7dccab'),
        );
        if (reason != null) onRemove?.call();
      } else {
        result.toast();
      }
    }

    _showReasonDialog(
      context: context,
      title: tr('common.widgets.video_popup_menu.title_193c113c'),
      sections: [
        if (reasons?.dislikeReasons case final list? when list.isNotEmpty)
          _DialogSection(
            actions: [
              for (final reason in list)
                _DialogChipAction(
                  label: reason.name!,
                  onPressed: (dialog) => submit(dialog, reason: reason),
                ),
            ],
          ),
        if (reasons?.feedbacks case final list? when list.isNotEmpty)
          _DialogSection(
            title: tr('common.widgets.video_popup_menu.title_8b2106ca'),
            actions: [
              for (final reason in list)
                _DialogChipAction(
                  label: reason.name!,
                  onPressed: (dialog) =>
                      submit(dialog, reason: reason, feedback: true),
                ),
            ],
          ),
      ],
      action: submit,
      actionLabel: tr('common.widgets.video_popup_menu.text_926a50b9'),
    );
  }

  List<_VideoCustomAction> _buildActions(BuildContext context) {
    return [
      if (videoItem.bvid?.isNotEmpty == true) ...[
        _VideoCustomAction(
          videoItem.bvid!,
          const Icon(CustomIcons.identifier_circle, size: 16),
          () => Utils.copyText(videoItem.bvid!),
        ),
        if (activeAccounts.main.isLogin)
          _VideoCustomAction(
            tr('common.widgets.video_popup_menu.videocustomaction_5d2cb017'),
            const Icon(MdiIcons.clockTimeEightOutline, size: 16),
            () => addToWatchLater(bvid: videoItem.bvid),
          ),
        if (videoItem.cid != null && prefs.read(K.enableAi))
          _VideoCustomAction(
            tr('common.widgets.video_popup_menu.videocustomaction_9d84b691'),
            const Icon(CustomIcons.ai_circle, size: 16),
            () async {
              final res = await loadVideoSummary(
                videoItem.bvid!,
                videoItem.cid!,
                videoItem.owner.mid,
                active: () => context.mounted,
              );
              if (res != null && context.mounted) {
                showAppDialog<void>(
                  context: context,
                  builder: (context) => Dialog(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: AiConclusionPanel.buildContent(
                        context,
                        Theme.of(context),
                        res,
                      ),
                    ),
                  ),
                );
              }
            },
          ),
      ],
      if (videoItem is! SpaceArchiveItem) ...[
        _VideoCustomAction(
          tr('common.widgets.video_popup_menu.videocustomaction_452f6f14', [
            videoItem.owner.name,
          ]),
          const Icon(MdiIcons.accountCircleOutline, size: 16),
          () => nav.space(videoItem.owner.mid),
        ),
        _VideoCustomAction(
          tr('common.widgets.video_popup_menu.videocustomaction_384a3e67'),
          const Icon(MdiIcons.accountOff, size: 16),
          () => _showLocalBlockDialog(context),
        ),
        _VideoCustomAction(
          tr('common.widgets.video_popup_menu.videocustomaction_2abc3ad8'),
          const Icon(MdiIcons.thumbDownOutline, size: 16),
          () => _showFeedDislikeDialog(context),
        ),
        _VideoCustomAction(
          tr('common.widgets.video_popup_menu.videocustomaction_0aaac02b', [
            videoItem.owner.name,
          ]),
          const Icon(Icons.person_add_alt_1_outlined, size: 16),
          _addWhitelistedUser,
        ),
        _VideoCustomAction(
          tr('common.widgets.video_popup_menu.videocustomaction_99cd9150', [
            videoItem.owner.name,
          ]),
          const Icon(MdiIcons.cancel, size: 16),
          () => showAppDialog<void>(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: Text(
                  tr('common.widgets.video_popup_menu.text_f56c6c82'),
                ),
                content: Text(
                  tr('common.widgets.video_popup_menu.text_cf53b92b', [
                    videoItem.owner.name,
                    videoItem.owner.mid,
                  ]),
                ),
                actions: [
                  TextButton(
                    onPressed: () async {
                      if (!dismissRoute(context)) return;
                      if (await saveLocalChange(
                        () => people.block(videoItem.owner.mid!),
                      )) {
                        onRemove?.call();
                      }
                    },
                    child: Text(
                      tr('common.widgets.video_popup_menu.text_384a3e67'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => dismissRoute(context),
                    child: Text(
                      tr('common.widgets.video_popup_menu.text_2cd0f3be'),
                      style: TextStyle(color: ColorScheme.of(context).outline),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      dismissRoute(context);
                      final res = await activeRelationships.change(
                        videoItem.owner.mid!,
                        .block,
                      );
                      if (res.isSuccess) {
                        onRemove?.call();
                      } else {
                        res.toast();
                      }
                    },
                    child: Text(
                      tr('common.widgets.video_popup_menu.text_36f33ada'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
      _VideoCustomAction(
        tr('common.widgets.video_popup_menu.videocustomaction_c20bae9f', [
          activeAccounts.anonymity.value
              ? tr('common.widgets.video_popup_menu.argument_498e1d59')
              : tr('common.widgets.video_popup_menu.argument_f88182fc'),
        ]),
        activeAccounts.anonymity.value
            ? const Icon(MdiIcons.incognitoOff, size: 16)
            : const Icon(MdiIcons.incognito, size: 16),
        toggleAnonymity,
      ),
    ];
  }

  void _showPopupMenu(BuildContext context) {
    final actions = _buildActions(context);
    showStaticPositionMenu<int>(
      context: context,
      items: [
        for (int i = 0; i < actions.length; i++)
          CustomPopupMenuItem<int>(
            value: i,
            height: menuItemHeight,
            child: Row(
              children: [
                actions[i].icon,
                const SizedBox(width: 8),
                Text(actions[i].title, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
      ],
    ).then((index) {
      if (index != null && context.mounted) {
        actions[index].onTap();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Material(
    // This menu sits above the card in a Stack. Its ink belongs above it too.
    type: MaterialType.transparency,
    child: CompactAction(
      minimumWidth: 36,
      label: MaterialLocalizations.of(context).showMenuTooltip,
      onPressed: () => _showPopupMenu(context),
      child: Icon(
        Icons.more_vert_outlined,
        color: ColorScheme.of(context).outline,
        size: iconSize,
      ),
    ),
  );
}
