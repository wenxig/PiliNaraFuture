import 'dart:async';
import 'dart:io';

void generate(bool check, {String root = '.'}) {
  final routes = Directory('$root/lib/routes');
  final aliases = <String, String>{};
  for (final file
      in routes
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()) {
    if (file.uri.pathSegments.last == 'params.dart' &&
        !File('${file.parent.path}/page.dart').existsSync()) {
      throw FormatException('参数声明缺少页面，${file.path}');
    }
  }
  final files =
      routes
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last == 'page.dart')
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final paths = <String, String>{};
  final ids = <String>{};
  final prefixes = <String>{};
  final codecs = StringBuffer();
  final codecImports = StringBuffer();
  final imports = StringBuffer();
  final factories = StringBuffer();
  final entries = StringBuffer();
  final targets = StringBuffer();
  for (final f in files) {
    final parts = f.path
        .substring(root.length + 1)
        .replaceAll('\\', '/')
        .split('/');
    final segments = parts.sublist(2, parts.length - 1);
    final path = '/${segments.join('/')}';
    final params = <String>{};
    for (final segment in segments) {
      if (RegExp(r'^_?[a-z][a-z0-9-]*$').hasMatch(segment)) continue;
      if (!RegExp(r'^\[[a-z][a-zA-Z0-9]*\]$').hasMatch(segment) ||
          !params.add(segment)) {
        throw FormatException('无效路径段 $segment，${f.path}');
      }
    }
    final shape = path.replaceAll(RegExp(r'\[\w+\]'), '[]');
    if (paths.containsKey(shape)) {
      throw FormatException('路径冲突 ${paths[shape]} 与 ${f.path}');
    }
    paths[shape] = f.path;
    final source = f.readAsStringSync();
    final codec = File('${f.parent.path}/params.dart');
    final codecSource = codec.existsSync() ? codec.readAsStringSync() : '';
    if (RegExp(r'Get\.(parameters|arguments)\b').hasMatch(source)) {
      throw FormatException('页面入口请使用 RouteInput，${f.path}');
    }
    if (!path.startsWith('/_session/') &&
        codecSource.isEmpty &&
        RegExp(r'input\.arguments(?:\s+as\s+\w+\b(?!\?)|\s*!)')
            .hasMatch(source)) {
      throw FormatException('公开页面需要可恢复的参数声明，${f.path}');
    }
    for (final segment in params) {
      final key = segment.substring(1, segment.length - 1);
      if (!source.contains('"$key"') &&
          !codecSource.contains('"$key"') &&
          !source.contains("'$key'") &&
          !codecSource.contains("'$key'") &&
          !source.contains('params: input.params')) {
        throw FormatException('入口未绑定路径参数 $key，${f.path}');
      }
    }
    final id = RegExp(r'\b(\w+)\(RouteInput\s+\w+\)')
        .firstMatch(source)
        ?.group(1);
    if (id == null || !ids.add(id)) {
      throw FormatException('缺失或重复的入口 $id，${f.path}');
    }
    if (!path.startsWith('/_session/') && params.isNotEmpty) {
      final keys = params.map((p) => p.substring(1, p.length - 1)).toList();
      final signature = keys
          .map(
            (k) =>
                "required ${k == 'id' || k == 'bvid' || k == 'musicId' ? 'String' : 'int'} $k",
          )
          .join(', ');
      final fields = keys.map((k) => "'$k': $k.toString()").join(', ');
      targets.writeln(
        "  static Uri $id({$signature}) => _uri(RouteId.$id, {$fields});",
      );
    }
    // Inserting an earlier file must not renumber every unrelated import.
    final snakeCase = id.replaceAllMapped(
      RegExp('[A-Z]'),
      (m) => '_${m[0]!.toLowerCase()}',
    );
    final prefix = 'route_$snakeCase';
    if (!prefixes.add(prefix)) {
      throw FormatException('路由别名冲突 $prefix，${f.path}');
    }
    imports.writeln(
      "import 'package:pilinarafuture/${parts.skip(1).join('/')}' as $prefix;",
    );
    if (!path.startsWith('/_session/') && id != 'root') {
      aliases['/$id'] = f.path;
    }
    if (codec.existsSync()) {
      if (!codecSource.contains(RegExp('RouteId\\.$id\\b'))) {
        throw FormatException('路由参数声明与 $id 不匹配，${codec.path}');
      }
      codecImports.writeln(
        "import 'package:pilinarafuture/routes/${segments.join('/')}/params.dart' as $prefix;",
      );
      codecs.writeln('  RouteId.$id: $prefix.contract,');
    }
    factories.writeln('  RouteId.$id: $prefix.$id,');
    entries.writeln("  $id('$path'),");
  }
  for (final alias in aliases.entries) {
    final owner = paths[alias.key];
    if (owner != null && owner != alias.value) {
      throw FormatException('旧地址冲突 $owner 与 ${alias.value}');
    }
  }
  if (check) {
    final named = RegExp(
      r'\bGet\.(?:toNamed|offNamed|offAllNamed|offAndToNamed)\s*(?:<[^>]+>)?\s*\(',
    );
    for (final file in Directory(
      '$root/lib',
    ).listSync(recursive: true, followLinks: false).whereType<File>()) {
      if (file.path.endsWith('.dart') &&
          named.hasMatch(file.readAsStringSync())) {
        throw FormatException('请使用文件路由，${file.path}');
      }
    }
  }
  if (!ids.contains('root')) throw StateError('缺少主页面');
  void output(String name, String code, {String folder = 'router'}) {
    final f = File('$root/lib/$folder/$name.dart');
    final content =
        '// Generated by tool/generate_routes.dart. Do not edit.\n$code';
    if (f.existsSync() && f.readAsStringSync() == content) return;
    if (check) throw StateError('请重新生成 ${f.path}');
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(content);
  }

  output('route_id', '''enum RouteId {
${entries.toString().trimRight().replaceFirst(RegExp(r',$'), ';')}

  const RouteId(this.pattern);
  final String pattern;
  String get legacy => this == root ? '/' : '/\$name';
  bool get sessionOnly => pattern.startsWith('/_session/');
}
''');
  output('contracts', """import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_contract.dart';
$codecImports
const contracts = <RouteId, RouteContract<dynamic>>{
$codecs};
""");
  output('targets', """import 'package:pilinarafuture/router/route_id.dart';

abstract final class Targets {
  static Uri _uri(RouteId id, Map<String,String> values) => Uri(
    pathSegments: id.pattern.split('/').map((part) =>
      part.startsWith('[') ? values[part.substring(1,part.length-1)]! : part),
  );

$targets}
""");
  output('pages', """import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

$imports
const pageFactories = <RouteId, Widget Function(RouteInput)>{
$factories};
""", folder: 'app');
}

Future<void> main(List<String> args) async {
  generate(args.contains('--check'));
  if (!args.contains('--watch')) return;
  Timer? timer;
  await for (final _ in Directory('lib/routes').watch(recursive: true)) {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 200), () {
      try {
        generate(false);
      } catch (e) {
        stderr.writeln(e);
      }
    });
  }
}
