import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final translations =
      jsonDecode(File('assets/i18n/zh-CN.json').readAsStringSync()) as Map;
  final roots = jsonDecode(
    File('settings/schema/catalog.json').readAsStringSync(),
  ) as List;
  final spec = jsonDecode(File('settings/schema-spec.json').readAsStringSync());
  final properties = spec[r'$defs']['node']['properties'] as Map;
  final actions = (properties['action']['enum'] as List).cast<String>();
  final domains = (properties['enum']['enum'] as List).cast<String>().toSet();
  if (domains.isEmpty ||
      domains.any((name) => !RegExp(r'^[A-Z][A-Za-z0-9]*$').hasMatch(name))) {
    throw const FormatException('设置枚举必须是 Dart 类型名');
  }
  if (actions.isEmpty ||
      actions.toSet().length != actions.length ||
      actions.any((name) => !RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(name))) {
    throw const FormatException('设置操作必须是唯一的 Dart 标识符');
  }
  final symbols = {
    for (final name in ['SettingBoxKey', 'VideoBoxKey', 'LocalCacheKey'])
      name: <String, String>{},
  };
  final keys = StringBuffer();
  final storedFields = StringBuffer();
  final slots = StringBuffer();
  final policies = StringBuffer();
  final fields = StringBuffer();
  final ids = <String>{};
  final addresses = <String>{};
  final dependencies = <String, String>{};
  final defaults = <String, String>{};
  final switches = <String>{};
  final names = <String>{};
  String literal(Object? v) {
    if (v is! String || !RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(v)) {
      throw FormatException('非法标识符 $v');
    }
    return "'$v'";
  }

  final built = Map<Map<String, dynamic>, String?>.identity();
  final groups = StringBuffer();
  var groupCount = 0;
  String? build(Map<String, dynamic> n) {
    final id = n['id'] ?? n['action'] ?? n['address'];
    if (n.containsKey('action') && n['title'] == null ||
        n.containsKey('children') && n['title'] == null ||
        n['key'] != null && n['address'] == null ||
        n['codec'] != null &&
            (n['codec'] != 'rounded' || n['storageType'] != 'int') ||
        n['address'] != null &&
            n['backup'] == 'standard' &&
            n['key'] == null &&
            n['storageType'] == null ||
        n['backup'] == 'secret' && n['title'] != null) {
      throw FormatException('节点声明不完整或不安全 $id');
    }
    if (!ids.add(id as String)) throw FormatException('重复节点 $id');
    if (n['platform'] != null && n['platform'] != 'mobile') {
      throw FormatException('未知平台 $id');
    }
    if (n.containsKey('defaultFrom')) {
      final source = n['defaultFrom'];
      if (n['type'] != 'bool' ||
          n['key'] is! String ||
          n.containsKey('default') ||
          source is! String ||
          !RegExp(r'^[a-zA-Z]\w*$').hasMatch(source)) {
        throw FormatException('非法开关默认来源 $id');
      }
      defaults[n['key'] as String] = source;
    }
    if (n['enabledBy'] != null) {
      if (n['key'] == null) throw FormatException('条件缺少字段 $id');
      dependencies[n['key'] as String] = n['enabledBy'] as String;
    }
    if (n['type'] == 'bool' && n['key'] != null) {
      switches.add(n['key'] as String);
    }
    if (n['title'] != null &&
        [n['key'], n['action'], n['children']].whereType<Object>().length !=
            1) {
      throw FormatException('节点类型冲突 $id');
    }
    if (n['title'] != null &&
        ['authors', 'speeds', 'PlayRepeat'].contains(n['type'])) {
      throw FormatException('该类型需要专用编辑器 $id');
    }
    final children = (n['children'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .map((child) => built[child])
        .whereType<String>()
        .toList();
    for (final attr in ['title', 'description', 'confirm']) {
      if (n[attr] != null && !translations.containsKey(n[attr])) {
        throw FormatException('缺少翻译 ${n[attr]}');
      }
    }
    if (n['address'] != null) {
      final address = literal(n['address']);
      if (!addresses.add(address)) throw FormatException('重复地址 $address');
      if (n['legacy'] == true) {
        final parts = (n['address'] as String).split('.');
        final group = parts.length == 1
            ? 'SettingBoxKey'
            : parts.first == 'video'
            ? 'VideoBoxKey'
            : 'LocalCacheKey';
        final name = (n['symbol'] ?? n['key'] ?? parts.last) as String;
        if (!RegExp(r'^[a-zA-Z]\w*$').hasMatch(name) ||
            symbols[group]!.containsKey(name)) {
          throw FormatException('重复的兼容键 $name');
        }
        symbols[group]![name] = parts.last;
      }
      final policy = n['backup'];
      if (!['standard', 'secret', 'device', 'cache'].contains(policy)) {
        throw FormatException('备份策略 $id');
      }
      policies.writeln('  $address: BackupPolicy.$policy,');
      if (n['storageType'] case final String type) {
        if (!const {
              'int',
              'bool',
              'String',
              'num',
              'RuleFilter',
              'Set<int>',
              'Map<int,String>',
              'List<num>',
              'List<int>',
              'List<String>',
              'List<Object?>',
              'Map<String,String>',
              'Map<String,Object?>',
            }.contains(type) ||
            n['key'] != null) {
          throw FormatException('非法存储类型 $id');
        }
        final name =
            (n['symbol'] ?? (n['address'] as String).split('.').last) as String;
        if (!RegExp(r'^[a-zA-Z]\w*$').hasMatch(name) || !names.add(name)) {
          throw FormatException('非法键 $name');
        }
        final decode = switch (type) {
          'int' when n['codec'] == 'rounded' => '_rounded',
          'Map<int,String>' => '_midMap',
          'Set<int>' => '_midSet',
          'List<int>' => '_intList',
          'List<String>' => '_stringList',
          'List<num>' => '_numbers',
          'List<Object?>' => '_list',
          'Map<String,String>' => '_strings',
          'Map<String,Object?>' => '_object',
          _ => '_scalar<$type>',
        };
        final domain = n['enum'];
        if (domain != null &&
            (!domains.contains(domain) ||
                !const {
                  'int',
                  'String',
                  'List<int>',
                  'List<String>',
                }.contains(type))) {
          throw FormatException('未知枚举或编码类型 $id');
        }
        final domainArg = switch (domain) {
          null => '',
          'CDNService' => ', cdn.CDNService.values',
          _ => ', $domain.values',
        };
        storedFields.writeln('  $address: K.$name,');
        final constructor =
            type == 'int' && domain != null && decode == '_scalar<int>'
            ? 'ChoiceKey<$domain>._($address$domainArg)'
            : 'StoredKey<$type>._($address, $decode$domainArg)';
        slots.writeln('  static const $name = $constructor;');
      }
      if (n['key'] != null) {
        final key = n['key'] as String;
        if (!RegExp(r'^[a-zA-Z]\w*$').hasMatch(key) || !names.add(key)) {
          throw FormatException('非法键 $key');
        }
        final value = n['default'];
        final min = n['minimum'] as num?;
        final max = n['maximum'] as num?;
        if ((min != null || max != null) &&
            (value is! num ||
                min != null && value < min ||
                max != null && value > max ||
                min != null && max != null && min >= max)) {
          throw FormatException('数值范围或默认值错误 $key');
        }
        final precision = n['precision'];
        if (precision != null &&
            (n['type'] != 'double' ||
                precision is! int ||
                precision < 0 ||
                precision > 3 ||
                [value, min, max].whereType<num>().any(
                  (v) => double.parse(v.toStringAsFixed(precision)) != v,
                ))) {
          throw FormatException('小数位数或数值精度错误 $key');
        }
        final init = switch (n['type']) {
          'authors' when value is Map && value.isEmpty =>
            'AuthorsKey._($address, {})',
          'speeds'
              when value is List && value.every((e) => e is num && e > 0) =>
            'SpeedsKey._($address, $value)',
          'PlayRepeat' when value == 'pause' =>
            'RepeatKey._($address, PlayRepeat.pause)',
          'int' when value is int =>
            'IntKey._($address, $value, ${n["minimum"]}, ${n["maximum"]})',
          'double' when value is num =>
            'DoubleKey._($address, ${value.toDouble()}, $min, $max${precision == null ? '' : ', $precision'})',
          'String' when value is String =>
            'TextKey._($address, ${jsonEncode(value).replaceAll(r"$", r"\$")})',
          'bool' when defaults.containsKey(key) =>
            'BoolKey._inherit($address, K.${defaults[key]})',
          'bool' when value == 'nonDebug' => 'BoolKey._($address, !kDebugMode)',
          'bool'
              when const {'mobile', 'ios', 'videoHardware'}.contains(value) =>
            'BoolKey._forDevice($address, _DeviceDefault.$value)',
          'bool' when value is bool => 'BoolKey._($address, $value)',
          'ShortsBackgroundMode'
              when ['blurredCover', 'black'].contains(value) =>
            'BackgroundKey._($address, ShortsBackgroundMode.$value)',
          _ => throw FormatException('类型或默认值错误 $key'),
        };
        fields.writeln('  $address: K.$key,');
        keys.writeln('  static const $key = $init;');
      }
    }
    if (n['title'] == null || n['children'] != null && children.isEmpty) {
      return null;
    }
    final props = <String>[
      if (n['platform'] == 'mobile') 'mobileOnly: true',
      if (n['enabledBy'] != null) 'enabledBy: K.${n["enabledBy"]}',
      for (final k in ['description', 'confirm'])
        if (n[k] != null) '$k: ${literal(n[k])}',
      if (n['icon'] != null)
        'icon: Icons.${literal(n["icon"]).replaceAll("'", "")}',
      if (n['key'] != null) 'field: K.${n["key"]}',
      if (n['action'] != null) 'action: SettingAction.${n["action"]}',
      if (children.isNotEmpty) 'children: [\n${children.join(",\n")}\n]',
    ];
    if (n['action'] != null &&
        (!actions.contains(n['action']) ||
            n['address'] != null ||
            n['action'] == 'clearCache' && n['confirm'] == null)) {
      throw FormatException('无效操作 $id');
    }
    final expression =
        'Node(${literal(id)}, ${literal(n["title"])}, ${props.join(", ")})';
    if (children.isEmpty) return expression;
    final ref = '_group${groupCount++}';
    groups.writeln('const $ref = $expression;');
    return ref;
  }

  // Post-order traversal also keeps generated Dart expression depth bounded.
  final stack = [
    for (final root in roots.reversed.cast<Map<String, dynamic>>())
      (root, false),
  ];
  while (stack.isNotEmpty) {
    final (node, visited) = stack.removeLast();
    if (visited) {
      built[node] = build(node);
    } else {
      stack.add((node, true));
      for (final child
          in (node['children'] as List? ?? []).reversed
              .cast<Map<String, dynamic>>()) {
        stack.add((child, false));
      }
    }
  }
  final nodes = roots
      .map((root) => built[root])
      .whereType<String>()
      .join(',\n');
  for (final graph in [dependencies, defaults]) {
    for (final name in graph.keys) {
      final visited = <String>{name};
      for (var dep = graph[name]; dep != null; dep = graph[dep]) {
        if (!switches.contains(dep)) throw FormatException('未知开关 $dep');
        if (!visited.add(dep)) throw FormatException('循环依赖 $name');
      }
    }
  }
  if (args.contains('--check')) {
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true, followLinks: false).whereType<File>()) {
      if (!file.path.endsWith('.dart') ||
          file.uri.pathSegments.contains('settings') &&
              file.uri.pathSegments.last == 'settings.dart') {
        continue;
      }
      if (RegExp(r'localBoxes\s*\.\s*(setting|video)\b')
          .hasMatch(file.readAsStringSync())) {
        throw StateError('请通过 prefs 访问配置 ${file.path}');
      }
    }
  }
  final output =
      """// Generated by tool/settings/generate.dart. Do not edit.
part of 'settings.dart';

enum SettingAction {
  ${actions.join(',\n  ')},
}

abstract final class K {
$keys$slots}

const storedFields = <String, StoredKey<Object>>{
$storedFields};

const registeredFields = <String, ReadKey<Object>>{
$fields};

const policies = <String, BackupPolicy>{
$policies};

$groups
const categories = <Node>[
$nodes
];
""";
  final legacy = StringBuffer(
    '// Generated by tool/settings/generate.dart. Do not edit.\n// ignore_for_file: constant_identifier_names\n',
  );
  for (final group in symbols.entries) {
    legacy.writeln('\nabstract final class ${group.key} {');
    for (final entry in group.value.entries) {
      legacy.writeln(
        '  static const String ${entry.key} = ${literal(entry.value)};',
      );
    }
    legacy.writeln('}');
  }
  for (final entry in {
    'lib/settings/catalog.g.dart': output,
    'lib/utils/storage_key.dart': legacy.toString(),
  }.entries) {
    final file = File(entry.key);
    if (args.contains('--check')) {
      if (file.readAsStringSync() != entry.value) {
        throw StateError('请重新生成 ${file.path}');
      }
    } else {
      file.writeAsStringSync(entry.value);
    }
  }
}
