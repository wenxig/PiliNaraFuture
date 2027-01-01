import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/application/profile.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/http/folder_page.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';

Future<LoadingState<ProfileFolderPage>> profileFolderPage(
  FolderSource source,
  int mid,
  int page,
  CancelToken token,
) => readFolderPage(
  source: source,
  mid: mid,
  page: page,
  size: 20,
  token: token,
  decode: (Map<String, dynamic>? data) {
    final rows =
        (data?['list'] as List?)
            ?.map(
              (row) => SpaceFavItemModel.fromJson(row as Map<String, dynamic>),
            )
            .toList() ??
        <SpaceFavItemModel>[];
    return (rows: rows, hasMore: data?['has_more'] != false && rows.isNotEmpty);
  },
);
