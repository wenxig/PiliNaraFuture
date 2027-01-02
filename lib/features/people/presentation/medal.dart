import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space/card.dart';
import 'package:pilinarafuture/utils/utils.dart';

/// Tap to reveal a medal, then tap to copy it. A profile refresh or a
/// user switch invalidates any pending lookup for the previous card.
class ProfileMedal extends StatefulWidget {
  const ProfileMedal({
    super.key,
    required this.profile,
    required this.style,
    required this.strutStyle,
    this.fetch = LiveHttp.liveMedalName,
    this.copy = Utils.copyText,
  });

  final SpaceCard profile;
  final TextStyle style;
  final StrutStyle strutStyle;
  final Future<LoadingState<String?>> Function(Object) fetch;
  final ValueChanged<String> copy;

  @override
  State<ProfileMedal> createState() => _ProfileMedalState();
}

class _ProfileMedalState extends State<ProfileMedal> {
  final _read = RequestSlot();

  @override
  void didUpdateWidget(ProfileMedal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.profile, widget.profile)) _read.invalidate();
  }

  @override
  void dispose() {
    _read.close();
    super.dispose();
  }

  void _tap() {
    final card = widget.profile;
    final id = card.mid;
    final name = card.medalName;
    if (name != null) {
      widget.copy(name);
      return;
    }
    if (id == null || id.isEmpty) return;
    _read.run((attempt) async {
      final owner = activeAccounts.captureMain();
      final result = await widget.fetch(id);
      if (!attempt.current || !owner.current || card.mid != id) return;
      if (result case Success(response: final name?)) {
        setState(() => card.medalName = name);
      } else if (result is Failure) {
        result.toast();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.profile.medalName;
    return PressTarget(
      onTap: _tap,
      child: MotionSize(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          tr('pages.member.widget.user_info_card.text_4648f6ee', [
            name == null ? '' : ': $name',
          ]),
          style: widget.style,
          strutStyle: widget.strutStyle,
        ),
      ),
    );
  }
}
