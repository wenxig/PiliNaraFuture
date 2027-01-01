import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';

/// The personal library and profile pages expose different fields for the
/// same two wire endpoints. Keep their decoders distinct, their requests shared.
Future<LoadingState<T>> readFolderPage<T, D>({
  required FolderSource source,
  required Object? mid,
  required int page,
  required int size,
  required T Function(D) decode,
  String? fallback,
  CancelToken? token,
}) async {
  final collected = source == FolderSource.collected;
  final result = await biliHttp.get(
    collected ? Api.userSubFolder : Api.userFavFolder,
    queryParameters: {
      'up_mid': mid,
      'ps': size,
      'pn': page,
      if (collected) 'platform': 'web',
    },
    options: Options(extra: {'account': activeAccounts.main}),
    cancelToken: token,
  );
  return result.payload(decode, fallback: fallback);
}
