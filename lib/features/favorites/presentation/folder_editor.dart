import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/data/folders.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Each editor owns its text, uploads and draft. A submitted snapshot cannot
/// be posted twice, even while the route is animating out.
final class FolderEditor extends ViewModel {
  FolderEditor(
    this.mediaId, {
    this._load = Folders.load,
    this._save = Folders.save,
  });

  final String? mediaId;
  final Future<LoadingState<FavFolderInfo>> Function(String) _load;
  final Future<LoadingState<FavFolderInfo>> Function(FolderDraft) _save;
  final title = TextEditingController();
  final intro = TextEditingController();
  final isPublic = signal(true);
  final cover = signal('');
  final state = signal<LoadingState<void>>(LoadingState.loading());
  final busy = signal(false);
  bool _isDefault = false;
  bool get isDefault => _isDefault;
  bool get editable => !disposed && state.value.isSuccess && !busy.value;
  bool _submitted = false;

  @override
  void initialize() {
    super.initialize();
    if (mediaId == null) {
      state.value = const Success(null);
    } else {
      load();
    }
  }

  Future<void> load() async {
    final id = mediaId;
    if (disposed || id == null || busy.peek() || state.peek().isSuccess) return;
    busy.value = true;
    state.value = LoadingState.loading();
    try {
      final result = await _load(id);
      if (disposed) return;
      if (result case Success(:final response)) {
        final access = FolderAccess(response.attr);
        _isDefault = access.isDefault;
        title.text = response.title;
        intro.text = response.intro ?? '';
        isPublic.value = access.isPublic;
        cover.value = response.cover;
        state.value = const Success(null);
      } else {
        state.value = result;
      }
    } finally {
      if (!disposed) busy.value = false;
    }
  }

  Future<Failure?> selectCover(
    Future<LoadingState<String>?> Function() select,
  ) async {
    if (!editable || isDefault) return null;
    busy.value = true;
    try {
      final result = await select();
      if (disposed) return null;
      if (result case Failure()) return result;
      if (result case Success(:final response)) cover.value = response;
      return null;
    } finally {
      if (!disposed) busy.value = false;
    }
  }

  Future<LoadingState<FavFolderInfo>?> submit() async {
    if (!editable || title.text.isEmpty) return null;
    busy.value = true;
    try {
      final result = await _save((
        mediaId: mediaId,
        title: title.text,
        intro: intro.text,
        cover: cover.peek(),
        isPublic: isPublic.peek(),
      ));
      if (disposed) return null;
      _submitted = result.isSuccess;
      return result;
    } finally {
      if (!disposed && !_submitted) busy.value = false;
    }
  }

  @override
  void release() {
    title.dispose();
    intro.dispose();
    super.release();
  }
}
