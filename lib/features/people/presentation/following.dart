import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/application/relationships.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/features/people/presentation/groups.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/relation/data.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

export 'package:pilinarafuture/features/people/application/relationships.dart'
    show FollowSnapshot;

enum _Choice { special, groups, unfollow }

/// A menu returns an intent. Every subsequent sheet belongs to the original
/// page and login, never to the departing menu's BuildContext.
Future<void> editFollowing({
  required BuildContext context,
  required int? mid,
  required bool isFollow,
  required ValueChanged<RelationData>? onChanged,
  RelationData? followStatus,
  Relationships? session,
}) async {
  final relations = session ?? activeRelationships;
  if (mid == null || !relations.canChange(mid)) return;
  feedBack();
  if (!isFollow) {
    final result = await relations.change(mid, .follow);
    if (!context.mounted || !relations.current) return;
    if (result.isSuccess) {
      SmartDialog.showToast(tr('utils.request_utils.showtoast_abf555e5'));
      onChanged?.call(const RelationData(attribute: 2));
    } else {
      result.toast();
    }
    return;
  }
  var previous = followStatus;
  if (previous?.tag == null) {
    final response = await relations.read(mid);
    if (!context.mounted || !relations.current) return;
    if (response is! Success<RelationData>) {
      response.toast();
      return;
    }
    previous = response.response;
  }
  final status = previous!;
  final special = status.special == 1;
  final label = tr(
    special ? 'following.removeSpecial' : 'following.addSpecial',
  );
  final choice = await showAppDialog<_Choice>(
    context: context,
    builder: (dialog) => SimpleDialog(
      clipBehavior: Clip.hardEdge,
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        for (final (action, text) in <(_Choice, String)>[
          (.special, label),
          (.groups, tr('utils.request_utils.text_4a48d745')),
          (.unfollow, tr('utils.request_utils.text_dc89d336')),
        ])
          DialogOption(
            onPressed: () => finishRoute(dialog, action),
            child: Text(text, style: const TextStyle(fontSize: 14)),
          ),
      ],
    ),
  );
  if (choice == null || !context.mounted || !relations.canChange(mid)) return;
  if (choice == .groups) {
    final tags = await editFollowGroups(
      context,
      relations,
      mid,
      status.tag ?? const [],
    );
    if (tags != null && context.mounted && relations.current) {
      onChanged?.call(status.withGroups(tags));
    }
    return;
  }
  final action = choice == .unfollow
      ? RelationChange.unfollow
      : special
      ? RelationChange.removeSpecial
      : RelationChange.addSpecial;
  final result = await relations.change(mid, action);
  if (!context.mounted || !relations.current) return;
  if (!result.isSuccess) {
    result.toast();
    return;
  }
  if (choice == .unfollow) {
    SmartDialog.showToast(tr('utils.request_utils.showtoast_4ee372ad'));
    onChanged?.call(const RelationData(attribute: 0));
  } else {
    SmartDialog.showToast(
      tr('utils.request_utils.showtoast_ca3b64a6', [label]),
    );
    final tags = {...?status.tag};
    if (special) {
      tags.remove(-10);
    } else {
      tags.add(-10);
    }
    onChanged?.call(status.withGroups(tags));
  }
}
