// dart run tool/compare_danmaku_history.dart CID YYYY-MM-DD YYYY-MM-DD DIR [--session-stdin]
// DIR contains the target video's frozen segment-*.pb. Successful responses
// are cached per CID and date so both strategies read exactly the same bytes.
import 'dart:convert';
import 'dart:io';

import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';

Future<void> main(List<String> args) async {
  final pipe = args.length == 5 && args.last == '--session-stdin';
  if (!pipe && args.length != 4) {
    throw const FormatException('CID 起始日期 结束日期 分段目录 [--session-stdin]');
  }
  final [rawCid, first, last, path] = args.take(4).toList();
  final cid = int.parse(rawCid);
  DateTime parse(String day) {
    final date = DateTime.parse('${day}T00:00:00Z');
    if (date.toIso8601String().substring(0, 10) != day) {
      throw FormatException('无效日期', day);
    }
    return date;
  }

  final days = parse(last).difference(parse(first)).inDays;
  if (days < 0 || days > 30) throw const FormatException('日期范围须在一个月内');
  final cookie = pipe ? _readSession() : Platform.environment['BILI_COOKIE'];
  final dir = Directory('$path/history-$cid')..createSync(recursive: true);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  var transfers = 0;
  Future<List<int>> fetch(String file, Uri uri) async {
    final cached = File('${dir.path}/$file');
    if (cached.existsSync()) return cached.readAsBytes();
    if (transfers++ > 0) await Future<void>.delayed(const Duration(seconds: 2));
    final req = await client.getUrl(uri);
    req.followRedirects = false;
    req.headers.set('referer', 'https://www.bilibili.com/');
    if (cookie != null) {
      req.headers.set('cookie', cookie);
    }
    final res = await req.close();
    final bytes = await res.fold(<int>[], (all, b) => all..addAll(b));
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    if (file.endsWith('.pb')) {
      if (res.headers.contentType?.mimeType != 'application/octet-stream') {
        throw FormatException('历史弹幕接口返回了非快照数据，业务状态 ${_code(bytes)}');
      }
      decodeSnapshot(bytes);
    } else {
      final code = _code(bytes);
      if (code != 0) throw StateError('历史索引失败 $code');
    }
    final tmp = File('${cached.path}.tmp');
    await tmp.writeAsBytes(bytes);
    await tmp.rename(cached.path);
    return bytes;
  }

  Future<List<DanmakuElem>> snapshot(String day) async => decodeSnapshot(
    await fetch(
      '$day.pb',
      Uri.https('api.bilibili.com', '/x/v2/dm/web/history/seg.so', {
        'oid': '$cid',
        'type': '1',
        'date': day,
      }),
    ),
  );
  final sets = {
    for (final name in ['current', 'back', 'daily']) name: <String>{},
  };
  final sentInRange = {for (final name in sets.keys) name: <String>{}};
  final firstSecond =
      parse(first).subtract(const Duration(hours: 8)).millisecondsSinceEpoch ~/
      1000;
  final endSecond = firstSecond + (days + 1) * 86400;
  void collect(String source, Iterable<DanmakuElem> items) {
    for (final item in items) {
      final id = danmakuId(item);
      if (id.isEmpty) throw const FormatException('弹幕缺少 ID');
      sets[source]!.add(id);
      final sent = item.ctime.toInt();
      if (sent >= firstSecond && sent < endSecond) sentInRange[source]!.add(id);
    }
  }

  var segments = 0, backRequests = 0, dailyRequests = 0;
  try {
    for (final f in Directory(path).listSync().whereType<File>().where(
      (f) => RegExp(r'/segment-\d+\.pb$').hasMatch(f.path),
    )) {
      segments++;
      collect(
        'current',
        DmSegMobileReply.fromBuffer(await f.readAsBytes()).elems,
      );
    }
    if (segments == 0) throw const FormatException('缺少冻结分段 segment-*.pb');
    for (var day = last; day.compareTo(first) >= 0;) {
      backRequests++;
      final items = await snapshot(day);
      collect('back', items);
      if (items.isEmpty) break;
      day = nextHistoryDay(day, items);
    }
    final months = {
      for (
        var d = parse(first);
        !d.isAfter(parse(last));
        d = d.add(const Duration(days: 1))
      )
        d.toIso8601String().substring(0, 7),
    };
    for (final month in months) {
      dailyRequests++;
      final bytes = await fetch(
        '$month.json',
        Uri.https('api.bilibili.com', '/x/v2/dm/history/index', {
          'oid': '$cid',
          'type': '1',
          'month': month,
        }),
      );
      for (final day
          in (jsonDecode(utf8.decode(bytes))['data'] as List? ?? [])
              .cast<String>()) {
        if (day.compareTo(first) < 0 || day.compareTo(last) > 0) continue;
        dailyRequests++;
        collect('daily', await snapshot(day));
      }
    }
    Map<String, Object> compare(Map<String, Set<String>> groups) => {
      'counts': groups.map((name, ids) => MapEntry(name, ids.length)),
      'differences': {
        for (final a in groups.entries)
          for (final b in groups.entries)
            if (a.key != b.key)
              '${a.key}-${b.key}': a.value.difference(b.value).toList()..sort(),
      },
    };
    final report = {
      'cid': cid,
      'first': first,
      'last': last,
      'requests': {
        'current': segments,
        'back': backRequests,
        'daily': dailyRequests,
      },
      'networkTransfers': transfers,
      ...compare(sets),
      'sentInBeijingDateRange': compare(sentInRange),
    };
    await File('${dir.path}/comparison.json').writeAsString(jsonEncode(report));
    stdout.writeln(report['counts']);
  } finally {
    client.close(force: true);
  }
}

String _readSession() {
  if (stdin.hasTerminal) {
    throw const FormatException('请通过标准输入管道传入会话，避免终端回显');
  }
  final value = stdin.readLineSync();
  if (value == null ||
      value.isEmpty ||
      value.contains(RegExp(r'[;\s\x00-\x1f\x7f]'))) {
    throw const FormatException('会话格式无效');
  }
  return 'SESSDATA=$value';
}

int? _code(List<int> bytes) {
  try {
    if (jsonDecode(utf8.decode(bytes)) case {'code': final int value}) {
      return value;
    }
  } on FormatException {
    // Never echo raw response content into diagnostics.
  }
  return null;
}
