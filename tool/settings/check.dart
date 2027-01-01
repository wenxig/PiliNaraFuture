import 'dart:io';

import 'generate.dart' as generator;

void main() {
  generator.main(['--check']);
  final root = Directory.current;
  final temp = Directory.systemTemp.createTempSync('settings_schema_');
  try {
    Directory.current = temp;
    for (final path in [
      'assets/i18n',
      'settings/schema',
      'lib/settings',
      'lib/utils',
    ]) {
      Directory(path).createSync(recursive: true);
    }
    File('${root.path}/settings/schema-spec.json').copySync(
      'settings/schema-spec.json',
    );
    File('assets/i18n/zh-CN.json').writeAsStringSync('{"test":"示例"}');
    final input = File('settings/schema/catalog.json');
    const field =
        '{"address":"a","key":"a","type":"bool","default":true,"title":"test","backup":"standard"}';
    void reject(String text) {
      input.writeAsStringSync(text);
      try {
        generator.main([]);
      } on FormatException {
        return;
      }
      throw StateError('错误声明通过检查 $text');
    }

    reject('[$field,$field]');
    reject('[${field.replaceFirst('{', '{"precision":1,')}]');
    final decimal = field
        .replaceFirst('bool', 'double')
        .replaceFirst('true', '0.67');
    for (final digits in [-1, 1, 1.5, 4]) {
      reject('[${decimal.replaceFirst('{', '{"precision":$digits,')}]');
    }
    reject('[${field.replaceFirst('true', '0')}]');
    reject('[${field.replaceFirst('test', 'missing')}]');
    reject('[${field.replaceFirst('{', '{"enabledBy":"a",')}]');
    reject('[${field.replaceFirst('{', '{"enabledBy":"absent",')}]');
    reject('[{"action":"unknown","title":"test"}]');
    final inherited = field.replaceFirst('"default":true', '"defaultFrom":"b"');
    final source = field.replaceAll('"a"', '"b"');
    reject('[$inherited]');
    reject(
      '[$inherited,${source.replaceFirst('"default":true', '"defaultFrom":"a"')}]',
    );
    reject(
      '[$inherited,${source.replaceFirst('bool', 'int').replaceFirst('true', '1')}]',
    );
    reject('[${field.replaceFirst('{', '{"defaultFrom":"b",')},$source]');
    reject('[${field.replaceFirst('true', '"unknown"')}]');
    input.writeAsStringSync('[$inherited,$source]');
    generator.main([]);
    generator.main(['--check']);
    for (final depth in [1, 10, 100, 1000]) {
      final buffer = StringBuffer('[');
      for (var i = 0; i < depth; i++) {
        buffer.write('{"id":"g$i","title":"test","children":[');
      }
      buffer
        ..write(field)
        ..write(']}' * depth);
      input.writeAsStringSync('$buffer]');
      generator.main([]);
      generator.main(['--check']);
      final output = File('lib/settings/catalog.g.dart').readAsStringSync();
      if (!output.contains('const _group${depth - 1} =') ||
          !output.contains('field: K.a')) {
        throw StateError('未完整生成 $depth 层目录');
      }
    }
  } finally {
    Directory.current = root;
    temp.deleteSync(recursive: true);
  }
}
