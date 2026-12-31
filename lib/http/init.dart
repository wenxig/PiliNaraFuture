import 'package:pilinarafuture/http/performance_interceptor.dart';
import 'package:pilinarafuture/http/network_proxy.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/accounts/account_manager/account_mgr.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/login_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:brotli/brotli.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:dio/io.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb, listEquals;

class Request {
  static final gzip = ZLibDecoder(gzip: true);
  static const brotli = BrotliDecoder();

  static final Request _instance = Request._internal();
  static late AccountManager accountManager;
  static final _enableHttp2 = !kIsWeb && Pref.enableHttp2;
  static late final Dio dio;
  static Dio? _resourceDio;
  static bool _initialized = false;

  /// Dedicated resource pool, including arbitrary user-selected CDN hosts.
  static Dio get resourceDio => _resourceDio ??= _cloneResourceDio();
  factory Request() => _instance;

  /// 设置cookie
  static void setCookie() {
    accountManager = AccountManager();
    dio.interceptors.add(accountManager);
    unawaited(AnonymousAccount().refreshCookies());
    Accounts.refresh();
    LoginUtils.setWebCookie();

    if (Accounts.main.isLogin) {
      final coin = Pref.userInfoCache?.money;
      if (coin == null) {
        setCoin();
      } else {
        GlobalData().coins = coin;
      }
    }
  }

  static Future<void> setCoin() async {
    final res = await UserHttp.getCoin();
    if (res case Success(:final response)) {
      GlobalData().coins = response;
    }
  }

  static final _activations = Map<Account, Future<void>>.identity();

  static Future<void> buvidActive(Account account) {
    if (account.activated) return Future.value();
    return _activations.putIfAbsent(
      account,
      () =>
          _activateBuvid(account)
              .whenComplete(() => _activations.remove(account)),
    );
  }

  static Future<void> _activateBuvid(Account account) async {
    try {
      // final html = await Request().get(Api.dynamicSpmPrefix,
      //     options: Options(extra: {'account': account}));
      // final String spmPrefix = _spmPrefixExp.firstMatch(html.data)!.group(1)!;
      final String randPngEnd = base64.encode([
        ...Iterable<int>.generate(32, (_) => Utils.random.nextInt(256)),
        0,
        0,
        0,
        0,
        73,
        69,
        78,
        68,
        ...Iterable<int>.generate(4, (_) => Utils.random.nextInt(256)),
      ]);

      final jsonData = json.encode({
        '3064': 1,
        '39c8': '333.1387.fp.risk',
        '3c43': {
          'adca': 'Linux',
          'bfe9': randPngEnd.substring(randPngEnd.length - 50),
        },
      });

      final response = await dio.post(
        Api.activateBuvidApi,
        data: {'payload': jsonData},
        options: Options(
          extra: {'account': account},
          contentType: Headers.jsonContentType,
        ),
      );
      final data = response.data;
      if (data is Map && data['code'] == 0) {
        account.activated = true;
      } else {
        await LoggerUtils.recordDiagnostic(
          '账号设备激活被拒绝',
          {'statusCode': response.statusCode},
          enabled: Pref.enableLog,
        );
      }
    } on DioException {
      // The request interceptor records the failure. Leave activation retryable.
    }
  }

  static Dio _cloneResourceDio() {
    final h11 = dio.clone(
      httpClientAdapter: kIsWeb
          ? createResourceClient().httpClientAdapter
          : IOHttpClientAdapter(
              createHttpClient: () => HttpClient()..autoUncompress = false,
            ),
    );
    final interceptors = h11.interceptors;
    for (var i = 0; i < interceptors.length; i++) {
      final elem = interceptors[i];
      if (elem is PerformanceInterceptor) {
        interceptors[i] = PerformanceInterceptor.resource();
      } else if (elem is RetryInterceptor) {
        interceptors[i] = elem.copyWith(client: h11);
      }
    }
    return h11;
  }

  static Timer? _networkChangeDebounce;

  static void _onConnectivityChanged(List<ConnectivityResult> result) {
    if (listEquals(result, const [ConnectivityResult.none])) {
      return;
    }
    _networkChangeDebounce?.cancel();
    _networkChangeDebounce = Timer(
      const Duration(milliseconds: 500),
      () => refreshProxy(networkChanged: true),
    );
  }

  static void _watchConnectivity() {
    Connectivity().onConnectivityChanged.skip(1).listen(_onConnectivityChanged);
  }

  static (IOHttpClientAdapter, ConnectionManager?) _createPool() {
    final allowBadCertificates = Pref.badCertificateCallback;

    final http11Adapter = IOHttpClientAdapter(
      createHttpClient: () {
        return NetworkProxy.apiClient()
          ..idleTimeout = const Duration(seconds: 15)
          ..autoUncompress = false
          ..badCertificateCallback = allowBadCertificates
              ? (cert, host, port) => true
              : null;
      },
    );

    final connectionManager = _enableHttp2
        ? ConnectionManager(
            supportedProtocols: const ['h2', 'http/1.1'],
            idleTimeout: const Duration(seconds: 15),
            onClientCreate: (uri, config) {
              config
                ..proxy = NetworkProxy.current.tunnel(uri)
                ..onBadCertificate = allowBadCertificates ? (_) => true : null;
            },
          )
        : null;
    return (http11Adapter, connectionManager);
  }

  static Future<void> refreshProxy({bool networkChanged = false}) async {
    if (kIsWeb) return;
    final before = NetworkProxy.current;
    await NetworkProxy.refresh();
    if (!_initialized) return;
    final after = NetworkProxy.current;
    if (!networkChanged &&
        before.mode == after.mode &&
        before.all == after.all &&
        before.http == after.http &&
        before.https == after.https &&
        listEquals(before.bypass, after.bypass)) {
      return;
    }
    final force = networkChanged && PlatformUtils.isIOS;
    final (h11, connectionManager) = _createPool();
    if (connectionManager != null) {
      (dio.httpClientAdapter as Http2Adapter)
        ..connectionManager.close(force: force)
        ..connectionManager = connectionManager
        ..fallbackAdapter.close(force: force)
        ..fallbackAdapter = h11;
    } else {
      dio
        ..httpClientAdapter.close(force: force)
        ..httpClientAdapter = h11;
    }
  }

  /*
   * config it and create
   */
  Request._internal() {
    //BaseOptions、Options、RequestOptions 都可以配置参数，优先级别依次递增，且可以根据优先级别覆盖参数
    BaseOptions options = BaseOptions(
      //请求基地址,可以包含子路径
      baseUrl: HttpString.apiBaseUrl,
      //连接服务器超时时间，单位是毫秒.
      connectTimeout: const Duration(milliseconds: 10000),
      //响应流上前后两次接受到数据的间隔，单位为毫秒。
      receiveTimeout: const Duration(milliseconds: 10000),
      //Http请求头.
      headers: kIsWeb
          ? null
          : {
              'user-agent': 'Dart/3.6 (dart:io)', // Http2Adapter不会自动添加标头
              if (!_enableHttp2) 'connection': 'keep-alive',
              'accept-encoding': 'br,gzip',
            },
      responseDecoder: _responseDecoder, // Http2Adapter没有自动解压
      persistentConnection: true,
    );

    dio = createBiliClient(options);
    if (!kIsWeb) {
      final (h11, connectionManager) = _createPool();
      dio.httpClientAdapter = _enableHttp2
          ? Http2Adapter(connectionManager, fallbackAdapter: h11)
          : h11;
    }

    // 先于其他Interceptor
    if (Pref.retryCount != 0) {
      dio.interceptors.add(
        RetryInterceptor(dio, Pref.retryCount, Pref.retryDelay),
      );
    }
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          if (error.type != DioExceptionType.cancel && Pref.enableLog) {
            unawaited(
              LoggerUtils.recordDiagnostic('网络请求失败', {
                'method': error.requestOptions.method,
                'host': error.requestOptions.uri.host,
                'statusCode': error.response?.statusCode,
                'errorType': error.type.name,
              }),
            );
          }
          handler.next(error);
        },
      ),
    );

    // 日志拦截器 输出请求、响应内容
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          request: false,
          requestHeader: false,
          responseHeader: false,
        ),
      );
    }

    dio
      ..transformer = BackgroundTransformer()
      ..options.validateStatus = (int? status) {
        return status != null && status >= 200 && status < 300;
      };

    _initialized = true;
    if (!kIsWeb) _watchConnectivity();
  }

  /*
   * get请求
   */
  Future<Response> get<T>(
    String url, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool resource = false,
  }) async {
    try {
      return await (resource ? resourceDio : dio).get<T>(
        url,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      return Response(
        data: {
          'message': await AccountManager.dioError(e),
        }, // 将自定义 Map 数据赋值给 Response 的 data 属性
        statusCode: e.response?.statusCode ?? -1,
        requestOptions: e.requestOptions,
      );
    }
  }

  /*
   * post请求
   */
  Future<Response> post<T>(
    String url, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    // if (kDebugMode) debugPrint('post-data: $data');
    try {
      return await dio.post<T>(
        url,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      AccountManager.toast(e);
      return Response(
        data: {
          'message': await AccountManager.dioError(e),
        }, // 将自定义 Map 数据赋值给 Response 的 data 属性
        statusCode: e.response?.statusCode ?? -1,
        requestOptions: e.requestOptions,
      );
    }
  }

  Future<Response> request<T>(
    String url, {
    Map<String, dynamic>? queryParameters,
    Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await dio.request<T>(
        url,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      return Response(
        data: {
          'message': await AccountManager.dioError(e),
        }, // 将自定义 Map 数据赋值给 Response 的 data 属性
        statusCode: e.response?.statusCode ?? -1,
        requestOptions: e.requestOptions,
      );
    }
  }

  /*
   * 下载文件
   */
  Future<Response> downloadFile(
    String urlPath,
    String savePath, {
    CancelToken? cancelToken,
  }) async {
    try {
      return await resourceDio.download(
        urlPath,
        savePath,
        cancelToken: cancelToken,
        // onReceiveProgress: (int count, int total) {
        // 进度
        // if (kDebugMode) debugPrint("$count $total");
        // },
      );
      // if (kDebugMode) debugPrint('downloadFile success: ${response.data}');
    } on DioException catch (e) {
      // if (kDebugMode) debugPrint('downloadFile error: $e');
      return Response(
        data: {
          'message': await AccountManager.dioError(e),
        },
        statusCode: e.response?.statusCode ?? -1,
        requestOptions: e.requestOptions,
      );
    }
  }

  static List<int> responseBytesDecoder(
    List<int> responseBytes,
    Map<String, List<String>> headers,
  ) => switch (headers['content-encoding']?.firstOrNull) {
    'gzip' => gzip.convert(responseBytes),
    'br' => brotli.convert(responseBytes),
    _ => responseBytes,
  };

  static String _responseDecoder(
    List<int> responseBytes,
    RequestOptions options,
    ResponseBody responseBody,
  ) => utf8.decode(
    responseBytesDecoder(responseBytes, responseBody.headers),
    allowMalformed: true,
  );
}
