import 'package:dio/dio.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/endpoint.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:pilinarafuture/models_new/account_myinfo/data.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/app_sign.dart';

/// All requests are pinned to the login that opened the editor, including
/// the asynchronous file preparation step before an avatar upload.
final class ProfileRequests {
  const ProfileRequests(this.account);
  final Account account;
  static const _client = {
    'build': '2001100',
    'c_locale': 'zh_CN',
    'channel': 'master',
    'mobi_app': 'android_hd',
    'platform': 'android',
    's_locale': 'zh_CN',
    'statistics': Constants.statistics,
  };
  Options _options({String? contentType}) =>
      Options(contentType: contentType, extra: {'account': account});

  Future<LoadingState<AccountMyInfoData>> load() async {
    final res = await biliHttp.get(
      Api.accountProfile,
      queryParameters: {..._client},
      options: _options(),
    );
    final state = res.payload(AccountMyInfoData.fromJson);
    if (state case Success(response: AccountMyInfoData(:final mid?))
        when mid != account.mid) {
      return malformedResponse();
    }
    return state;
  }

  Future<LoadingState<void>> update(ProfileType field, String value) async {
    final key = account.accessKey;
    if (key == null || key.isEmpty) {
      return Failure(tr('pages.member_profile.view.showtoast_4b746560'));
    }
    final parameter = switch (field) {
      .uname => 'uname',
      .sign => 'user_sign',
      .birthday => 'birthday',
      .sex => 'sex',
    };
    final data = {'access_key': key, ..._client, parameter: value};
    AppSign.appSign(data);
    final res = await biliHttp.post(
      field.updatePath,
      data: data,
      options: _options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  Future<LoadingState<void>> upload(MultipartFile image) async {
    final res = await biliHttp.post(
      Api.updateFace,
      queryParameters: {'csrf': account.csrf},
      data: FormData.fromMap({
        'dopost': 'save',
        'DisplayRank': 10000,
        'face': image,
      }),
      options: _options(),
    );
    return res.acknowledge();
  }
}
