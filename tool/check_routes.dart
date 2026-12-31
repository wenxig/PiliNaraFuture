import 'dart:io';

import 'generate_routes.dart';

void main() {
  generate(true);
  final fixture = Directory.systemTemp.createTempSync('routes_');
  try {
    final root = fixture.path;
    Directory('$root/lib/router').createSync(recursive: true);
    File write(String path, String content) {
      final file = File('$root/lib/routes/$path');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
      return file;
    }

    void rejects(String path, String source, String reason) {
      final file = write(path, source);
      try {
        generate(true, root: root);
        throw StateError('未拒绝 $path');
      } on FormatException catch (error) {
        if (!error.message.contains(reason)) rethrow;
      } finally {
        file.deleteSync();
      }
    }

    write('page.dart', 'Widget root(RouteInput _) => Home();');
    final page = write(
      'space/[mid]/page.dart',
      "Widget member(RouteInput input) => Space(input.positive('mid'));",
    );
    generate(false, root: root);
    generate(true, root: root);
    List<String> existingBindings() => [
      for (final name in ['app/pages', 'router/contracts'])
        ...File('$root/lib/$name.dart').readAsLinesSync().where(
          (line) =>
              line.contains('routes/space/') ||
              line.contains('RouteId.member:'),
        ),
    ];
    final contract = write(
      'space/[mid]/params.dart',
      'const contract = RouteId.member;',
    );
    generate(false, root: root);
    final original = existingBindings();
    final earlier = write(
      'alpha/page.dart',
      'Widget newSection(RouteInput _) => Home();',
    );
    generate(false, root: root);
    generate(true, root: root);
    if (original.length != 4 || original.join() != existingBindings().join()) {
      throw StateError('新增入口改变了已有页面的导入或绑定');
    }
    rejects(
      'beta/page.dart',
      'Widget new_section(RouteInput _) => Home();',
      '别名冲突',
    );
    earlier.deleteSync();
    contract.deleteSync();
    generate(false, root: root);
    rejects(
      'space/[id]/page.dart',
      "Widget other(RouteInput input) => Space(input.positive('id'));",
      '路径冲突',
    );
    rejects(
      'member/page.dart',
      'Widget shadow(RouteInput _) => Home();',
      '旧地址冲突',
    );
    rejects(
      'bad/[id]/page.dart',
      "Widget bad(RouteInput input) => Space(input.positive('mid'));",
      '未绑定',
    );
    rejects(
      'bad/page.dart',
      'Widget bad(RouteInput input) => Detail(input.arguments as Map);',
      '可恢复',
    );
    rejects('bad/params.dart', 'const contract = null;', '缺少页面');
    rejects(
      'bad/page.dart',
      'Widget bad(RouteInput input) => Detail(Get.arguments);',
      'RouteInput',
    );
    rejects(
      'bad/page.dart',
      "Widget bad(RouteInput _) => Get.toNamed('/home');",
      '文件路由',
    );
    page.deleteSync();
    try {
      generate(true, root: root);
    } on StateError catch (error) {
      if (!error.message.contains('请重新生成')) rethrow;
      generate(false, root: root);
      generate(true, root: root);
      return;
    }
    throw StateError('未发现已删除的页面');
  } finally {
    fixture.deleteSync(recursive: true);
  }
}
