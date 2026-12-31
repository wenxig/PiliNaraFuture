import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/group.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class DynMentionController
    extends ListPageModel<List<MentionGroup>?, MentionGroup> {
  final focusNode = FocusNode();
  final controller = TextEditingController();

  final Signal<bool> enableClear = signal(false);

  final selection = ItemSelection<MentionItem>.byValue();

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    selection.clear();
    return super.onRefresh();
  }

  @override
  Future<LoadingState<List<MentionGroup>?>> customGetData() =>
      DynamicsHttp.dynMention(keyword: controller.text);

  @override
  void release() {
    focusNode.dispose();
    controller.dispose();
    selection.dispose();
    super.release();
  }
}
