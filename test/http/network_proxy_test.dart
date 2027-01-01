import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/widgets/network_proxy_dialog.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

// Keep both paths on loopback, even if a routing regression chooses DIRECT.
class _LocalRoutes extends ResourceHttpOverrides {
  _LocalRoutes(this.originPort);
  final int originPort;
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, host, port) => Socket.startConnect(
          InternetAddress.loopbackIPv4,
          port ?? originPort,
        );
}

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() async {
    await localBoxes.setting.clear();
    NetworkProxy.current = const ProxyPolicy();
  });

  test('默认跟随系统，迁移旧手动代理，显式直连优先', () async {
    expect(NetworkProxy.mode, ProxyMode.system);
    expect(prefs.read(K.proxyAll), isFalse);
    await prefs.writeAll([
      K.enableSystemProxy.to(true),
      K.systemProxyHost.to('proxy.test'),
      K.systemProxyPort.to('8080'),
    ]);
    await NetworkProxy.refresh();
    expect(NetworkProxy.current.mode, ProxyMode.custom);
    expect(
      NetworkProxy.current.directive(Uri.parse('https://api.bilibili.com')),
      'PROXY proxy.test:8080',
    );
    await prefs.write(K.networkProxyMode.to('direct'));
    await NetworkProxy.refresh();
    expect(
      NetworkProxy.current.directive(Uri.parse('https://api.bilibili.com')),
      'DIRECT',
    );
  });

  test('HTTP 和 HTTPS 分别匹配系统代理并遵守例外边界', () {
    final policy = ProxyPolicy.system({
      'http': 'proxy.test:8080',
      'https': 'http://[::1]:3128',
      'bypass': '*.internal.test;example.org',
    }, all: true);
    String route(String url) => policy.directive(Uri.parse(url));
    expect(route('http://api.test'), 'PROXY proxy.test:8080');
    expect(route('https://api.test'), 'PROXY [::1]:3128');
    for (final host in [
      'localhost',
      '127.0.0.1',
      '[::1]',
      'a.internal.test',
      'example.org',
    ]) {
      expect(route('https://$host'), 'DIRECT');
    }
    expect(route('https://notexample.org'), 'PROXY [::1]:3128');
  });

  test('自定义代理拒绝无效参数，不静默回退直连', () {
    for (final host in ['', 'http://host', 'a;b', 'host:123', 'a@b', 'a/b']) {
      expect(ProxyPolicy.endpoint(host, '80'), isNull);
    }
    for (final port in ['0', '65536', '-1', 'abc']) {
      expect(ProxyPolicy.endpoint('localhost', port), isNull);
    }
    expect(ProxyPolicy.endpoint('::1', '65535')?.host, '::1');
    expect(ProxyPolicy.endpoint('localhost', '80', 'user', ''), isNull);
    expect(
      () =>
          const ProxyPolicy(mode: ProxyMode.custom)
              .resolve(Uri.parse('https://api.test')),
      throwsStateError,
    );
  });

  test('安全存储中的密码只用于原主机、端口和用户名', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await NetworkProxy.savePassword('proxy.test', '8888', 'user', 'pass');
    expect(await NetworkProxy.password('proxy.test', '8888', 'user'), 'pass');
    expect(await NetworkProxy.password('other.test', '8888', 'user'), '');
    expect(await NetworkProxy.password('proxy.test', '8080', 'user'), '');
    expect(await NetworkProxy.password('proxy.test', '8888', 'other'), '');
    expect(localBoxes.setting.values, isEmpty);
  });

  test('HTTP/2 CONNECT 使用原始认证值，播放器 URI 保留转义', () {
    final proxy = ProxyPolicy.endpoint(
      'proxy.test',
      '8888',
      'user',
      'p@ss:%/字',
    )!;
    final policy = NetworkProxy.current = ProxyPolicy(
      mode: .custom,
      http: proxy,
      https: proxy,
      all: true,
    );
    final target = Uri.parse('https://api.test/path');
    expect(policy.tunnel(target)?.userInfo, 'user:p@ss:%/字');
    expect(policy.directive(target), 'PROXY user:p@ss:%/字@proxy.test:8888');
    expect(
      Uri.parse(NetworkProxy.mediaOptions(target.toString())['http-proxy']!)
          .host,
      'proxy.test',
    );
  });

  test('仅 API、全部和直连切换覆盖资源及播放器', () {
    final proxy = Uri.parse('http://127.0.0.1:8080');
    final api = Uri.parse('https://api.bilibili.com');
    final cdn = Uri.parse('https://i0.hdslb.com/a');
    final custom = Uri.parse('https://speed.example.com/b');
    for (final all in [false, true, false]) {
      final policy = NetworkProxy.current = ProxyPolicy(
        mode: .custom,
        http: proxy,
        https: proxy,
        all: all,
      );
      expect(policy.resolve(api), proxy);
      expect(policy.resolve(cdn), all ? proxy : null);
      expect(policy.resolve(custom, resource: true), all ? proxy : null);
      expect(
        NetworkProxy.mediaOptions(custom.toString())['http-proxy'],
        all ? proxy.toString() : null,
      );
      expect(NetworkProxy.mediaOptions('http://127.0.0.1:1234/media'), isEmpty);
    }
  });

  test('本地代理实际收到 API、开启后的资源及 Basic 认证', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => origin.close(force: true));
    origin.listen((request) {
      expect(
        request.headers.value(HttpHeaders.proxyAuthorizationHeader),
        isNull,
      );
      request.response
        ..write('direct')
        ..close();
    });
    final requests = <String>[];
    final auth = <String?>[];
    server.listen((request) {
      requests.add(request.uri.toString());
      auth.add(request.headers.value(HttpHeaders.proxyAuthorizationHeader));
      request.response
        ..write('ok')
        ..close();
    });
    final proxy = ProxyPolicy.endpoint(
      '127.0.0.1',
      '${server.port}',
      'user',
      'pass',
    )!;
    await HttpOverrides.runWithHttpOverrides(() async {
      final api = createApiClient();
      final resources = createResourceClient();
      try {
        NetworkProxy.current = ProxyPolicy(mode: .custom, http: proxy);
        expect((await api.get<String>('http://api.invalid/foo')).data, 'ok');
        expect(
          (await resources.get<String>('http://cdn.invalid/bar')).data,
          'direct',
        );
        NetworkProxy.current = ProxyPolicy(
          mode: .custom,
          http: proxy,
          all: true,
        );
        expect(
          (await resources.get<String>('http://cdn.invalid/bar')).data,
          'ok',
        );
        NetworkProxy.current = const ProxyPolicy(mode: .direct);
        expect(
          (await resources.get<String>('http://cdn.invalid/bar')).data,
          'direct',
        );
        expect(
          (await api.get<String>('http://api.invalid/foo')).data,
          'direct',
        );
        expect(requests, ['http://api.invalid/foo', 'http://cdn.invalid/bar']);
        expect(
          auth,
          List.filled(2, 'Basic ${base64Encode(utf8.encode('user:pass'))}'),
        );
      } finally {
        api.close(force: true);
        resources.close(force: true);
      }
    }, _LocalRoutes(origin.port));
  });

  testWidgets('通过设置目录保存自定义代理及资源范围，再切回直连', (tester) async {
    const channel = MethodChannel('PiliNaraFuture/networkProxy');
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await prefs.write(K.enableSystemProxy.to(true));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogTile(node: findSettingNode('networkProxy')!),
        ),
      ),
    );
    Future<void> tapText(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tapText('网络代理');
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'proxy.example.org',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '8080');
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tapText('全部走代理');
    await tapText('确认');
    expect(find.textContaining('保存失败'), findsNothing);
    expect(find.textContaining('请检查主机'), findsNothing);
    expect(NetworkProxy.current.mode, ProxyMode.custom);
    expect(find.byType(NetworkProxyDialog), findsNothing);
    expect(NetworkProxy.current.all, isTrue);
    expect(NetworkProxy.current.http?.host, 'proxy.example.org');
    expect(prefs.modified(K.enableSystemProxy), isFalse);
    await tapText('网络代理');
    await tapText('自定义代理');
    await tapText('不使用代理');
    await tapText('确认');
    expect(NetworkProxy.current.mode, ProxyMode.direct);
    expect(prefs.read(K.systemProxyPort), '8080');
  });

  testWidgets('切换模式时隐藏无关字段，错误配置不会写入', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NetworkProxyDialog())),
    );
    expect(find.text('跟随系统代理'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
    Future<void> select(String name) async {
      await tester.tap(find.byType(MorphDropdown<ProxyMode>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    await select('不使用代理');
    expect(find.byType(SwitchListTile), findsNothing);
    await select('自定义代理');
    expect(find.byType(TextFormField), findsNWidgets(5));
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(find.textContaining('请检查主机'), findsOneWidget);
    expect(prefs.modified(K.networkProxyMode), isFalse);
    await select('跟随系统代理');
    expect(find.byType(TextFormField), findsNothing);
  });
}
