import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/application/relationships.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models_new/relation/data.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

final _sessions = Expando<Relationships>();
Relationships get activeRelationships {
  final account = activeAccounts.main;
  return _sessions[account] ??= Relationships(RelationshipRequests(account));
}

final class RelationshipRequests implements RelationshipSource {
  const RelationshipRequests(this._account);
  final Account _account;
  @override
  bool get current => identical(_account, activeAccounts.main);

  Options _options({String? contentType, Map<String, Object>? headers}) =>
      Options(
        contentType: contentType,
        headers: headers,
        extra: {'account': _account},
      );

  @override
  Future<LoadingState<RelationData>> fetch(int mid) async {
    final res = await biliHttp.get(
      Api.relation,
      options: _options(),
      queryParameters: {'fid': mid},
    );
    return res.payload(RelationData.fromJson);
  }

  @override
  Future<LoadingState<void>> change(int mid, RelationChange change) async {
    final act = switch (change) {
      RelationChange.follow => 1,
      RelationChange.unfollow => 2,
      RelationChange.block => 5,
      RelationChange.unblock => 6,
      RelationChange.removeFan => 7,
      RelationChange.addSpecial || RelationChange.removeSpecial => null,
    };
    if (act == null) return _special(mid, change == .addSpecial);
    final isBlock = act == 5;
    if (isBlock && !_account.isLogin) {
      await people.block(mid);
      return const Success(null);
    }
    final res = await biliHttp.post(
      Api.relationMod,
      queryParameters: {
        'statistics': '{"appId":100,"platform":5}',
        'x-bili-device-req-json':
            '{"platform":"web","device":"pc","spmid":"333.1387"}',
      },
      data: {
        'fid': mid,
        'act': act,
        're_src': 11,
        'gaia_source': 'web_main',
        'spmid': '333.1387',
        'extend_content': jsonEncode({
          "entity": "user",
          "entity_id": mid,
          'fp': BrowserUa.pc,
        }),
        'csrf': _account.csrf,
      },
      options: _options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          'origin': 'https://space.bilibili.com',
          'referer': 'https://space.bilibili.com/$mid/dynamic',
          'user-agent': BrowserUa.pc,
        },
      ),
    );
    if (res.failure case final problem?) return problem;
    if (!current) return const Failure(null, kind: FailureKind.cancelled);
    if (isBlock) {
      await people.block(mid);
    } else if (act == 6) {
      await people.unblock(mid);
    }
    return const Success(null);
  }

  Future<LoadingState<void>> _special(int fid, bool isAdd) async {
    final res = await biliHttp.post(
      isAdd ? Api.addSpecial : Api.delSpecial,
      data: {'fid': fid, 'csrf': _account.csrf},
      options: _options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  @override
  Future<LoadingState<void>> setGroups(int mid, List<int> groups) async {
    final res = await biliHttp.post(
      Api.addUsers,
      queryParameters: {
        'x-bili-device-req-json':
            '{"platform":"web","device":"pc","spmid":"333.1387"}',
      },
      data: {
        'fids': mid.toString(),
        'tagids': groups.isEmpty ? '0' : groups.join(','),
        'csrf': _account.csrf,
      },
      options: _options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }
}
