import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/composer/panel.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

abstract class PlainTextComposer extends ComposerPanel<String> {
  const PlainTextComposer({
    super.key,
    super.initialValue,
    super.onSave,
  });
}

abstract class PlainTextComposerState<T extends PlainTextComposer>
    extends ComposerPanelState<T> {
  @override
  late final TextEditingController editController;

  @override
  void initPubState() {
    editController = TextEditingController(
      text: widget.initialValue,
    );
    if (widget.initialValue?.trim().isNotEmpty == true) {
      enablePublish.value = true;
    }
  }

  @override
  void onSave() => widget.onSave?.call(editController.text);

  @override
  Future<void> onPublish() {
    feedBack();
    return onCustomPublish();
  }
}
