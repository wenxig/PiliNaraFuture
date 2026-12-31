import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

typedef FolderDraft = ({
  String? mediaId,
  String title,
  String intro,
  bool isPublic,
  String cover,
});

abstract final class Folders {
  static Future<LoadingState<FavFolderInfo>> load(String id) =>
      FavHttp.favFolderInfo(mediaId: id);

  static Future<LoadingState<FavFolderInfo>> save(FolderDraft draft) =>
      FavHttp.addOrEditFolder(
        isAdd: draft.mediaId == null,
        mediaId: draft.mediaId,
        title: draft.title,
        privacy: draft.isPublic ? 0 : 1,
        cover: draft.cover,
        intro: draft.intro,
      );

  static Future<LoadingState<String>> upload(String path) async {
    final result = await MsgHttp.uploadImage(
      path: path,
      bucket: 'medialist',
      dir: 'cover',
    );
    return switch (result) {
      Failure() => result,
      Success(response: {'location': final String url}) when url.isNotEmpty =>
        Success(url),
      _ => malformedResponse(),
    };
  }
}
