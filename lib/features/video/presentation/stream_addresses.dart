import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';

typedef StreamAddresses = ({String video, String audio});
Future<StreamAddresses?> editStreamAddresses(
  BuildContext context, {
  required String video,
  required String audio,
}) {
  Widget field({
    required String label,
    required String initialValue,
    required ValueChanged<String> onChanged,
  }) => TextFormField(
    minLines: 1,
    maxLines: 3,
    autocorrect: false,
    enableSuggestions: false,
    onChanged: onChanged,
    initialValue: initialValue,
    decoration: InputDecoration(
      label: Text(label),
      border: const OutlineInputBorder(),
    ),
  );
  return showAppDialog<StreamAddresses>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      constraints: Style.dialogFixedConstraints,
      title: Text(tr('pages.video.controller.text_7fd2e035')),
      content: Column(
        spacing: 20,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          field(
            label: tr('playback.videoAddress'),
            initialValue: video,
            onChanged: (value) => video = value,
          ),
          field(
            label: tr('playback.audioAddress'),
            initialValue: audio,
            onChanged: (value) => audio = value,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context, (video: video, audio: audio)),
          child: Text(tr('pages.video.controller.text_fac2a67a')),
        ),
      ],
    ),
  );
}
