import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/services/thread_ripper/media_proxy_server.dart';
import 'package:pilinarafuture/services/thread_ripper/proxy_url.dart';
import 'package:pilinarafuture/services/thread_ripper/thread_ripper_manager.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

/// 任务 3.2 回归：getCdnUrl 关闭 Thread Ripper 时与既有行为完全一致；
/// 开启时改写为本地代理 URL。
void main() {
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp(
      'pili_tr_getcdnurl_test',
    );
    Hive.init(tempDir.path);
    localBoxes.setting = await Hive.openBox('test_setting_tr_getcdnurl');
  });
  tearDownAll(() async {
    await Hive.deleteBoxFromDisk('test_setting_tr_getcdnurl');
    await ThreadRipperProxy.instance.close();
  });

  const urlA =
      'https://upos-sz-mirrorali.bilivideo.com/upgcxcode/00/1/a.m4s?e=x&upsig=y';
  const urlB =
      'https://upos-sz-mirrorcos.bilivideo.com/upgcxcode/00/1/a.m4s?e=x&upsig=y';

  test('屏蔽 PCDN 时仅含边缘地址的分 P 仍能使用官方镜像', () async {
    await prefs.write(K.enableThreadRipper.to(true));
    await prefs.write(K.threadRipperBlockPcdn.to(true));
    final manager = ThreadRipperManager.I..beginVideo();
    addTearDown(manager.endVideo);
    await manager.warm();
    for (final host in [
      'cache.nexusedgeio.com',
      '192.0.2.1',
      'new-edge.example',
    ]) {
      const path = '/upgcxcode/01/123.m4s?os=mcdn&upsig=y';
      final edge = 'https://$host:4483/v1/resource$path';
      final result = VideoUtils.getCdnUrl([edge], useThreadRipper: true);
      final parsed = parseProxyPath(Uri.parse(result).path)!;
      final descriptor = ThreadRipperProxy.instance.registry.lookup(
        parsed.token,
      )!;
      expect(parsed.url, 'https://${CDNService.ali.host}$path');
      expect(descriptor.candidates, hasLength(greaterThan(1)));
      for (final candidate in descriptor.candidates) {
        expect(candidate.host, isNot(host));
        expect(candidate.url, endsWith(path));
        expect(Uri.parse(candidate.url).port, 443);
      }
    }
  });

  test('同一分 P 的包装主地址不能挤掉两条可用于官方镜像的备用地址', () async {
    await prefs.write(K.enableThreadRipper.to(true));
    await prefs.write(K.threadRipperBlockPcdn.to(true));
    final manager = ThreadRipperManager.I..beginVideo();
    addTearDown(manager.endVideo);
    await manager.warm();
    const path = '/upgcxcode/29/06/123/123-1-30280.m4s';
    const wrapped =
        'https://a.mcdn.bilivideo.cn:8082/v1/resource$path'
        '?os=mcdn&traceid=edge&sign=x&upsig=first';
    const first = 'os=mcdn&trid=one&upsig=first';
    const second = 'os=mcdn&trid=two&upsig=second';
    const urls = [
      wrapped,
      'https://b.edge.mountaintoys.cn:4483$path?$first',
      'https://c.edge.mountaintoys.cn:4483$path?$second',
    ];
    final result = VideoUtils.getCdnUrl(
      urls,
      useThreadRipper: true,
      isAudio: true,
    );
    final parsed = parseProxyPath(Uri.parse(result).path)!;
    final descriptor = ThreadRipperProxy.instance.registry.lookup(
      parsed.token,
    )!;
    expect(parsed.url, endsWith('$path?$first'));
    final probes = descriptor.candidates.take(2).map((c) => Uri.parse(c.url));
    expect(probes.map((uri) => uri.host).toSet(), hasLength(2));
    expect(probes.map((uri) => uri.query), [first, second]);
    expect(
      descriptor.candidates.any((c) => c.url.contains('traceid=edge')),
      isFalse,
    );

    await prefs.write(K.threadRipperBlockPcdn.to(false));
    final unblocked = VideoUtils.getCdnUrl(
      urls,
      useThreadRipper: true,
      isAudio: true,
    );
    final token = parseProxyPath(Uri.parse(unblocked).path)!.token;
    final candidates = ThreadRipperProxy.instance.registry
        .lookup(token)!
        .candidates;
    expect(candidates.map((c) => c.url), containsAll(urls));
  });

  test('OFF: baseUrl 选择返回首个 URL，行为不变', () async {
    await prefs.write(K.enableThreadRipper.to(false));
    final result = VideoUtils.getCdnUrl(
      const [urlA, urlB],
      defaultCDNService: CDNService.baseUrl,
    );
    expect(result, urlA);
  });

  test('ON: baseUrl 选择改写为本地代理 URL', () async {
    await prefs.write(K.enableThreadRipper.to(true));
    final manager = ThreadRipperManager.I..beginVideo();
    addTearDown(manager.endVideo);
    await manager.warm();
    final port = ThreadRipperProxy.instance.port!;
    final result = VideoUtils.getCdnUrl(
      const [urlA, urlB],
      defaultCDNService: CDNService.baseUrl,
      useThreadRipper: true,
      bandWidth: 2000000,
    );
    expect(result, startsWith('http://127.0.0.1:$port/tr/'));
    // 解码路径应还原为原 URL（透传兜底可用）
    final encoded = result.split('/tr/').last.split('/').first;
    final decoded = utf8.decode(
      base64Url.decode(encoded.padRight((encoded.length + 3) & ~3, '=')),
    );
    expect(decoded, urlA);
  });
}
