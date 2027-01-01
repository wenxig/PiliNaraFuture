import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models/search/result.dart';

typedef AuthorChoice = ({int mid, String name});

class AuthorLookup {
  const AuthorLookup();

  static AuthorChoice choice(int mid, String? raw) {
    final name = raw?.trim();
    return (mid: mid, name: name == null || name.isEmpty ? 'UID:$mid' : name);
  }

  /// null indicates a failed search, empty means no matching users.
  Future<List<AuthorChoice>?> search(String keyword, CancelToken token) async {
    final result = await SearchHttp.searchByType<SearchUserData>(
      query: SearchQuery(.bili_user, keyword, 1),
      cancelToken: token,
    );
    if (result case Success(:final response)) {
      return [
        for (final user in response.list ?? const <SearchUserItemModel>[])
          if (user.mid case final int mid when mid > 0) choice(mid, user.uname),
      ];
    }
    return null;
  }

  Future<String?> name(int mid) async {
    final result = await MemberHttp.memberCardInfo(mid: mid);
    if (result case Success(:final response)) return response.card?.name;
    return null;
  }
}
