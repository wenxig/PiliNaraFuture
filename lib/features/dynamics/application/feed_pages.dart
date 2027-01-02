import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

/// An entirely filtered page may be followed by visible posts. Never request
/// the same cursor twice if the service fails to advance or loops backwards.
Future<LoadingState<DynamicsDataModel>> loadDynamicPages(
  String? offset,
  Future<LoadingState<DynamicsDataModel>> Function(String? cursor) fetch,
) async {
  final seen = {offset ?? ''};
  var cursor = offset;
  while (true) {
    final result = await fetch(cursor);
    if (result case Success(:final response) when response.loadNext == true) {
      cursor = response.offset;
      if (cursor != null && cursor.isNotEmpty && seen.add(cursor)) continue;
      response
        ..loadNext = false
        ..hasMore = false;
    }
    return result;
  }
}
