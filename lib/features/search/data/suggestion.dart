import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

Future<String?> defaultSearchSuggestion() async {
  try {
    final res = await biliHttp.get(
      Api.searchDefault,
      queryParameters: await WbiSign.makSign({'web_location': 333.1365}),
    );
    return res
        .mapEnvelope<String>((map) => map['data']?['name'] as String? ?? '')
        .dataOrNull;
  } on Exception {
    return null;
  }
}
