import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/article/article_view/data.dart';
import 'package:pilinarafuture/utils/url_utils.dart';

typedef ArticleLocation = ({String type, String id});

extension ArticleUrl on ArticleLocation {
  String get url => type == 'read'
      ? 'https://www.bilibili.com/read/cv$id'
      : 'https://www.bilibili.com/opus/$id';
}

final class ArticleDocument {
  const ArticleDocument(
    this.location,
    this.subject,
    this.replyType, {
    this.article,
    this.opus,
  });
  final ArticleLocation location;
  final int subject;
  final int replyType;
  final ArticleViewData? article;
  final DynamicItemModel? opus;
}

/// The two representations may refer back to each other. Each read resolves
/// each representation at most once and preserves the readable original.
final class ArticleSource {
  const ArticleSource({
    this._redirect = UrlUtils.parseRedirectUrl,
    this._article = DynamicsHttp.articleView,
    this._opus = DynamicsHttp.opusDetail,
  });
  final Future<String?> Function(String) _redirect;
  final Future<LoadingState<ArticleViewData>> Function({required int cvId})
  _article;
  final Future<LoadingState<DynamicItemModel>> Function({
    required String opusId,
  })
  _opus;
  static const _malformed = Failure(null, kind: FailureKind.malformed);
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
  static final _opusPath = RegExp(r'^/opus/(\d+)/?$');

  Future<LoadingState<ArticleDocument>> resolve(
    ArticleLocation entry, {
    required bool Function() current,
  }) async {
    if (!current()) return _cancelled;
    var location = entry;
    if (entry.type == 'read') {
      final url = await _redirect('${entry.url}/');
      if (!current()) return _cancelled;
      final uri = url == null ? null : Uri.tryParse(url);
      if (uri != null &&
          (uri.host == 'www.bilibili.com' || uri.host == 'bilibili.com')) {
        final id = _opusPath.firstMatch(uri.path)?.group(1);
        if (id != null) location = (type: 'opus', id: id);
      }
    }
    if (location.type == 'read') {
      return _read(location.id, current, resolveOpus: true);
    }
    final res = await _opus(opusId: location.id);
    if (!current()) return _cancelled;
    if (res is Failure) return res;
    final opus = res.dataOrNull;
    if (opus == null) return _malformed;
    if (opus.fallback?.id case final id?) {
      return _read(id, current, resolveOpus: false);
    }
    return _document(location, opus);
  }

  LoadingState<ArticleDocument> _document(
    ArticleLocation entry,
    DynamicItemModel opus, [
    ArticleViewData? article,
  ]) {
    final subject = int.tryParse(opus.basic?.commentIdStr ?? '');
    final replyType = opus.basic?.commentType;
    if (subject == null || replyType == null) return _malformed;
    return Success(
      ArticleDocument(entry, subject, replyType, article: article, opus: opus),
    );
  }

  Future<LoadingState<ArticleDocument>> _read(
    String id,
    bool Function() current, {
    required bool resolveOpus,
  }) async {
    final cvId = int.tryParse(id);
    if (cvId == null) return _malformed;
    final result = await _article(cvId: cvId);
    if (!current()) return _cancelled;
    if (result is Failure) return result;
    final article = result.dataOrNull;
    if (article == null) return _malformed;
    final opusId = article.dynIdStr;
    if (resolveOpus && opusId != null && opusId.isNotEmpty) {
      final extra = await _opus(opusId: opusId);
      if (!current()) return _cancelled;
      final opus = extra.dataOrNull;
      if (opus != null && opus.fallback?.id == null) {
        final document = _document((type: 'opus', id: opusId), opus, article);
        if (document.isSuccess) return document;
      }
    }
    return Success(
      ArticleDocument((type: 'read', id: id), cvId, 12, article: article),
    );
  }
}
