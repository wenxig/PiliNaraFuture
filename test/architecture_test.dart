import 'package:flutter_test/flutter_test.dart';

import '../tool/check_architecture.dart';

void main() {
  test('conditional exports and bracketed routes resolve to actual files', () {
    final graph = Architecture({
      'router/entry.dart': Source('router/entry.dart', '''
        // import 'not_a_dependency.dart';
        import 'package:pilinarafuture/routes/[id]/page.dart'
          if (dart.library.js_interop) '../routes/web.dart';
        export '../routes/[id]/page.dart' show Example;
      '''),
      'routes/[id]/page.dart': Source('routes/[id]/page.dart', '''
        import '../../router/entry.dart';
        class Example { static const key = 1, _hidden = 2; }
        enum Tab { first, second }
        const _private = 1;
      '''),
      'routes/web.dart': Source('routes/web.dart', "part 'child.dart';"),
      'routes/child.dart': Source('routes/child.dart', "part of 'web.dart';"),
    });
    expect(graph.violations, isEmpty);
    expect(graph.modules['router'], {'routes': 2});
    expect(graph.sources['routes/[id]/page.dart']!.symbols, [
      'Example',
      'Example.key',
      'Tab',
      'Tab.first',
      'Tab.second',
    ]);
    expect(graph.cycles.single, ['router/entry.dart', 'routes/[id]/page.dart']);
    expect(graph.mutual.single, graph.cycles.single);
    expect(
      graph.sources['router/entry.dart']!.dependencies['routes/[id]/page.dart'],
      {'import', 'export'},
    );
  });

  test('protected layers reject UI imports and indirect cycles', () {
    final graph = Architecture({
      'domain/a.dart': Source('domain/a.dart', "export 'b.dart';"),
      'domain/b.dart': Source('domain/b.dart', "import 'c.dart';"),
      'domain/c.dart': Source('domain/c.dart', '''
        import 'a.dart';
        import 'package:flutter/widgets.dart';
        import 'missing.dart';
      '''),
    });
    expect(graph.mutual, isEmpty);
    expect(graph.violations, contains(contains('Dependency cycle')));
    expect(graph.violations, contains(contains('Missing dependency')));
    expect(
      graph.violations,
      contains(contains('package:flutter/widgets.dart')),
    );
  });
}
