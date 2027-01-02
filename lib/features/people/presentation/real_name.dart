import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

Future<void> showUserRealName(BuildContext context, String mid) async {
  final res = await UserHttp.getUserRealName(mid);
  if (!context.mounted) return;
  if (res case Success(:final response)) {
    final show = !response.name.isNullOrEmpty;
    showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: SelectionText(
          show ? response.name! : response.rejectPage?.title ?? '',
        ),
        content: show ? null : Text(response.rejectPage?.text ?? ''),
        actions: [
          TextButton(
            onPressed: () => dismissRoute(context),
            child: Text(tr('utils.request_utils.text_3fd47edc')),
          ),
        ],
      ),
    );
  } else {
    res.toast();
  }
}
