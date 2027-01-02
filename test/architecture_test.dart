import 'package:flutter_test/flutter_test.dart';

import '../tool/check_architecture.dart';
import '../tool/contracts/motion.dart';

void main() {
  test(
    'independent page entry points must not depend on each other in a loop',
    () {
      final sources = {
        'pages/video/intro.dart': "import '../reply/list.dart';",
        'pages/reply/list.dart': '',
        'pages/reply/compose.dart': "export '../video/targets.dart';",
        'pages/video/targets.dart': '',
      };
      final graph = Architecture({
        for (final e in sources.entries) e.key: Source(e.key, e.value),
      });
      expect(graph.cycles, isEmpty);
      expect(graph.pages.cycles, [
        ['reply', 'video'],
      ]);
      expect(graph.violations.single, contains('Module cycle in pages'));
      expect(graph.report()['pageModules'], graph.pages.report());
    },
  );

  test(
    'module cycles can cross unrelated files, helpers and conditional exports',
    () {
      final sources = {
        'features/search/application/previews.dart':
            "import '../../../shared.dart';",
        'shared.dart': "export 'pure.dart' if (dart.library.io) 'features/replies/application/list.dart';",
        'pure.dart': '',
        'features/replies/application/list.dart': '',
        'features/replies/application/form.dart':
            "import '../../search/domain/terms.dart';",
        'features/search/domain/terms.dart': '',
      };
      final graph = Architecture({
        for (final e in sources.entries) e.key: Source(e.key, e.value),
      });
      expect(graph.cycles, isEmpty);
      expect(graph.features.cycles, [
        ['replies', 'search'],
      ]);
      expect(graph.features.paths['search']!['replies'], [
        'features/search/application/previews.dart',
        'shared.dart',
        'features/replies/application/list.dart',
      ]);
      expect(graph.violations.single, contains('Module cycle in features'));
    },
  );

  test('one edge ends at the next module and includes the shortest route', () {
    final sources = {
      'features/a/data/a.dart': "import '../../../shared.dart';",
      'features/a/data/b.dart': "import '../../b/data/c.dart';",
      'shared.dart': "import 'features/b/data/c.dart';",
      'features/b/data/c.dart': "import '../../c/data/d.dart';",
      'features/c/data/d.dart': '',
      'features/no_edges/domain/e.dart': '',
    };
    final graph = Architecture({
      for (final e in sources.entries) e.key: Source(e.key, e.value),
    });
    expect(graph.violations, isEmpty);
    expect(graph.features.paths['a'], {
      'b': ['features/a/data/b.dart', 'features/b/data/c.dart'],
    });
    expect(graph.features.paths['b']!.keys, ['c']);
    expect(graph.features.paths['no_edges'], isEmpty);
    expect(graph.report()['featureModules'], graph.features.report());
  });

  test('entry point closure follows exports, conditional imports and parts, excluding test-only code', () {
    final graph = Architecture({
      'main.dart': Source(
        'main.dart',
        "import 'platform.dart' if (dart.library.js_interop) 'web.dart';",
      ),
      'platform.dart': Source('platform.dart', "export 'api.dart';"),
      'web.dart': Source('web.dart', ''),
      'api.dart': Source('api.dart', "part 'api_impl.dart';"),
      'api_impl.dart': Source('api_impl.dart', "part of 'api.dart';"),
      'unused.dart': Source('unused.dart', "import 'old.dart';"),
      'old.dart': Source('old.dart', ''),
      'grpc/view.dart': Source('grpc/view.dart', "import 'protocol.dart';"),
      'grpc/protocol.dart': Source('grpc/protocol.dart', ''),
    });
    expect(
      graph.reachable,
      unorderedEquals([
        'main.dart',
        'platform.dart',
        'web.dart',
        'api.dart',
        'api_impl.dart',
      ]),
    );
    expect(graph.detached, [
      'grpc/protocol.dart',
      'grpc/view.dart',
      'old.dart',
      'unused.dart',
    ]);
    expect(graph.violations, [
      'No application entry point reaches: old.dart',
      'No application entry point reaches: unused.dart',
    ]);
  });
  test('non-route UI and helpers cannot pull in a concrete page', () {
    const target = 'pages/detail/view.dart';
    final files = [
      'app/links.dart',
      'common/widgets/row.dart',
      'features/video/presentation/buttons.dart',
      'utils/open.dart',
      'plugin/player/view.dart',
      'routes/detail/page.dart',
    ];
    final graph = Architecture({
      target: Source(target, ''),
      for (final path in files)
        path: Source(
          path,
          "import 'package:pilinarafuture/pages/detail/view.dart';",
        ),
    });
    expect(
      graph.violations.where((v) => v.contains('importing a page')),
      hasLength(5),
    );
    expect(graph.violations, isNot(contains(contains('routes/detail'))));
  });

  test('retired settings facade cannot be reintroduced', () {
    const file = 'utils/storage_pref.dart';
    final graph = Architecture({file: Source(file, 'class Example {}')});
    expect(graph.violations.single, contains('typed keys'));
  });
  test('elements cannot be invalidated manually by calls or callbacks', () {
    final audit = MotionAudit();
    Source('pages/example.dart', '''
    void show() {
      (context as Element).markNeedsBuild();
      register(element.markNeedsBuild);
      // A reference to markNeedsBuild in documentation is fine.
      print('markNeedsBuild');
    }
    ''', motion: audit);
    expect(audit.violations, hasLength(2));
    expect(audit.violations, everyElement(contains('markNeedsBuild')));
  });

  test(
    'check shared motion entry points and inventory custom gesture regions',
    () {
      final audit = MotionAudit();
      Source('pages/example.dart', '''
      void build() {
        showDialog<int>(context:context);
        m.showModalBottomSheet(context:context);
        final route = new DialogRoute<String>();
        const AnimatedSize();
        NoDeadlineTapGestureRecognizer()..onTap = action;
        // showDialog(context:context);
        const PressTarget(onTap:action,child:Text("action"));
        showAppDialog(context:context);
        GestureDetector(onHorizontalDragStart:start);
        GestureDetector(onTap:toggle,onDoubleTap:zoom);
      }
    ''', motion: audit);
      Source(
        'design/motion/modal.dart',
        'void open() => showDialog();',
        motion: audit,
      );
      Source(
        'common/widgets/gesture/linked_content.dart',
        'void makeTap() => NoDeadlineTapGestureRecognizer();',
        motion: audit,
      );
      expect(audit.violations, hasLength(5));
      expect(audit.violations.last, contains('TextLinks.tap()'));
      expect(audit.counts, {'PressTarget': 1, 'showAppDialog': 1});
      expect(audit.manualTaps['pages/example.dart'], hasLength(1));
    },
  );

  test('the design system accepts values and callbacks but no feature or storage implementations', () {
    final graph = Architecture({
      'design/icon.dart': Source('design/icon.dart', '''
          import 'package:flutter/widgets.dart';
          import '../platform/environment.dart';
          export '../features/chat/presentation/editor.dart';
        '''),
      'design/field.dart': Source(
        'design/field.dart',
        "import '../storage/boxes.dart';",
      ),
      for (final path in [
        'features/chat/presentation/editor.dart',
        'platform/environment.dart',
        'storage/boxes.dart',
      ])
        path: Source(path, ''),
    });
    expect(graph.violations, hasLength(2));
    expect(graph.violations, everyElement(contains('Design components')));
  });

  test('pages cannot reintroduce global controller or route lookup', () {
    final graph = Architecture({
      'pages/main.dart': Source(
        'pages/main.dart',
        "import 'package:get/get.dart';",
      ),
      'services/old.dart': Source(
        'services/old.dart',
        "export 'package:get/instance_manager.dart';",
      ),
      'pages/ok.dart': Source(
        'pages/ok.dart',
        "import 'package:get_it/example.dart';",
      ),
    });
    expect(graph.violations, hasLength(2));
    expect(graph.violations, everyElement(contains('global lookups')));
  });

  test('data cannot import screens or routes, including conditional exports', () {
    final graph = Architecture({
      'models/a.dart': Source('models/a.dart', "import '../router/main.dart';"),
      'models_new/b.dart': Source(
        'models_new/b.dart',
        "export '../models/a.dart' if (dart.library.io) '../pages/menu.dart';",
      ),
      'router/main.dart': Source('router/main.dart', ''),
      'pages/menu.dart': Source('pages/menu.dart', ''),
    });
    expect(graph.violations, hasLength(2));
    expect(graph.violations, everyElement(contains('Models cannot import')));
  });

  test('models reject transitive UI imports and mutual record definitions', () {
    final graph = Architecture({
      'models/a.dart': Source('models/a.dart', "import '../utils/types.dart';"),
      'utils/types.dart': Source('utils/types.dart', '''
        export '../models/a.dart';
        import 'package:flutter/widgets.dart';
      '''),
    });
    expect(
      graph.violations,
      unorderedEquals([
        contains('utils/types.dart -> package:flutter/widgets.dart'),
        contains('Dependency cycle: models/a.dart, utils/types.dart'),
      ]),
    );
  });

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
    expect(graph.violations, [
      'Dependency cycle: router/entry.dart, routes/[id]/page.dart',
    ]);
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

  test('HTTP has no access to dialogs, screens or presentation helpers', () {
    final graph = Architecture({
      'http/request.dart': Source('http/request.dart', '''
        import 'package:flutter/foundation.dart';
        import 'package:flutter/services.dart';
        import 'package:flutter/widgets.dart';
        import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
        export '../features/video/presentation/feedback.dart';
      '''),
      'features/video/presentation/feedback.dart': Source(
        'features/video/presentation/feedback.dart',
        '',
      ),
    });
    expect(graph.violations, hasLength(3));
    expect(graph.violations, everyElement(contains('HTTP cannot present UI')));
  });

  test('only routes build pages and the router cannot do network lookups', () {
    final graph = Architecture({
      'main.dart': Source('main.dart', "import 'app/pages.dart';"),
      'app/pages.dart': Source(
        'app/pages.dart',
        "import '../pages/home.dart';",
      ),
      'pages/home.dart': Source(
        'pages/home.dart',
        "import '../router/navigation.dart';",
      ),
      'router/navigation.dart': Source('router/navigation.dart', '''
        import '../app/pages.dart';
        import '../pages/home.dart';
        import '../http/feed.dart';
      '''),
      'http/feed.dart': Source('http/feed.dart', ''),
    });
    expect(
      graph.violations,
      unorderedEquals([
        contains('app/pages.dart -> pages/home.dart'),
        contains('router/navigation.dart -> app/pages.dart'),
        contains('router/navigation.dart -> pages/home.dart'),
        contains('router/navigation.dart -> http/feed.dart'),
        'Dependency cycle: app/pages.dart, pages/home.dart, router/navigation.dart',
      ]),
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

  test('features and infrastructure cannot import the startup entrypoint', () {
    final graph = Architecture({
      'main.dart': Source('main.dart', 'void main() {}'),
      'pages/login.dart': Source('pages/login.dart', "import '../main.dart';"),
    });
    expect(
      graph.violations,
      unorderedEquals([
        contains('pages/login.dart -> main.dart'),
        'No application entry point reaches: pages/login.dart',
      ]),
    );
  });

  test('feature data and application logic cannot present UI', () {
    final graph = Architecture({
      'features/books/domain/item.dart': Source(
        'features/books/domain/item.dart',
        "import '../data/read.dart';",
      ),
      'features/books/data/read.dart': Source(
        'features/books/data/read.dart',
        "import 'package:flutter/foundation.dart'; export '../presentation/item.dart';",
      ),
      'features/books/presentation/item.dart': Source(
        'features/books/presentation/item.dart',
        '',
      ),
      'features/books/application/logic.dart': Source(
        'features/books/application/logic.dart',
        "import 'package:signals_flutter/signals_flutter.dart';",
      ),
      'storage/legacy.dart': Source(
        'storage/legacy.dart',
        "export 'package:flutter/material.dart';",
      ),
    });
    expect(
      graph.violations,
      unorderedEquals([
        contains('Feature domain violation'),
        contains('data cannot present UI'),
        contains('application cannot present UI'),
        contains('storage cannot present UI'),
      ]),
    );
  });

  test('a foundation cycle through a helper is still a violation', () {
    final graph = Architecture({
      'http/api.dart': Source(
        'http/api.dart',
        "import '../utils/client.dart';",
      ),
      'utils/client.dart': Source(
        'utils/client.dart',
        "export '../http/api.dart';",
      ),
      'runtime/host.dart': Source(
        'runtime/host.dart',
        "import '../utils/client.dart';",
      ),
    });
    expect(
      graph.violations,
      unorderedEquals([
        contains('Dependency cycle: http/api.dart, utils/client.dart'),
        contains('Layer violation: runtime/host.dart'),
      ]),
    );
  });
}
