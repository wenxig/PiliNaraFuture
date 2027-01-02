import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/picker.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/group.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';

class DynMentionController
    extends ComposerResults<List<MentionGroup>?, MentionGroup> {
  final selection = ItemSelection<MentionItem>.byValue();

  @override
  Future<void> onRefresh() {
    selection.clear();
    return super.onRefresh();
  }

  @override
  Future<LoadingState<List<MentionGroup>?>> customGetData() =>
      DynamicsHttp.dynMention(keyword: keyword, cancelToken: pageRead.token);

  @override
  void release() {
    selection.dispose();
    super.release();
  }
}
