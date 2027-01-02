import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/application/assignment.dart';
import 'package:pilinarafuture/features/favorites/data/assignment.dart';
import 'package:pilinarafuture/features/favorites/presentation/assignment_sheet.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// The player contributes only a stable resource and its own display state.
/// Neither the folder list nor tentative selections live in the player.
mixin FavMixin {
  Signal<bool> get hasFav;
  bool get favoriteActive;
  (Object, int)? get getFavRidType;
  void updateFavCount(int count);

  FavoriteAssignment? _pending;

  FavoriteAssignment? _beginAssignment() {
    if (!favoriteActive) return null;
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_14a2c5dc'),
      );
      return null;
    }
    if (_pending?.current == true) return null;
    final resource = getFavRidType;
    if (resource == null) return null;
    return _pending = FavoriteAssignment(
      ResourceFolders(resource.$1, resource.$2),
      active: () => favoriteActive && getFavRidType == resource,
      onSaved: (saved) {
        if (hasFav.peek() == saved) return;
        updateFavCount(saved ? 1 : -1);
        hasFav.value = saved;
      },
    );
  }

  void showFavBottomSheet(BuildContext context, {bool isLongPress = false}) {
    if (isLongPress && !prefs.read(K.enableQuickFav)) return;
    if (!isLongPress && prefs.read(K.enableQuickFav)) {
      quickFavorite();
    } else {
      _showFolders(context);
    }
  }

  Future<void> _showFolders(BuildContext context) async {
    final edit = _beginAssignment();
    if (edit == null) return;
    try {
      await showAssignmentSheet(context, edit);
    } finally {
      if (identical(_pending, edit)) _pending = null;
    }
  }

  Future<void> quickFavorite() async {
    final edit = _beginAssignment();
    if (edit == null) return;
    final preferred = prefs.stored(K.quickFavId);
    SmartDialog.showLoading<void>(
      msg: tr('pages.common.common_intro_controller.msg_7af78bc8'),
    );
    LoadingState<bool>? ack;
    try {
      ack = await edit.quick(
        remove: hasFav.peek(),
        preferred: preferred,
        forgetPreferred: () {
          if (prefs.stored(K.quickFavId) == preferred) {
            prefs.remove(K.quickFavId);
          }
        },
      );
    } finally {
      SmartDialog.dismiss<void>();
      if (identical(_pending, edit)) _pending = null;
    }
    if (ack case Success(:final response)) {
      SmartDialog.showToast(
        response
            ? tr('pages.common.common_intro_controller.showtoast_76f8baa2')
            : tr('pages.common.common_intro_controller.showtoast_90368c21'),
      );
    } else if (ack != null) {
      ack.toast();
    }
  }
}
