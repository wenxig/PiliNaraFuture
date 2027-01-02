import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

import 'contracts/api.dart';
import 'contracts/modules.dart';
import 'contracts/motion.dart';

const _prefix = 'package:pilinarafuture/';

/// Count distinct file pairs, not individual show/hide clauses. Include every
/// conditional target so an import used only on Web cannot bypass the check.
final class Source {
  Source(String path, String content, {ApiAudit? audit, MotionAudit? motion}) {
    final unit = parseString(content: content, path: path).unit;
    audit?.add(path, unit);
    motion?.add(path, unit);
    final base = Uri.parse('$_prefix$path');
    void add(StringLiteral literal, String reason) {
      final uri = base.resolve(literal.stringValue!).toString();
      final target = uri.startsWith(_prefix)
          ? Uri.decodeComponent(uri.substring(_prefix.length))
          : uri;
      (dependencies[target] ??= {}).add(reason);
    }

    for (final directive in unit.directives.whereType<UriBasedDirective>()) {
      final kind = switch (directive) {
        ImportDirective() => 'import',
        ExportDirective() => 'export',
        PartDirective() => 'part',
      };
      add(directive.uri, kind);
      if (directive is NamespaceDirective) {
        for (final config in directive.configurations) {
          add(config.uri, '$kind if ${config.name.toSource()}');
        }
      }
    }
    for (final declaration in unit.declarations) {
      symbols.addAll(_symbols(declaration).where((s) => !s.startsWith('_')));
    }
  }

  final dependencies = <String, Set<String>>{};
  final symbols = <String>[];

  static Iterable<String> _symbols(CompilationUnitMember declaration) sync* {
    switch (declaration) {
      case TopLevelVariableDeclaration(:final variables):
        for (final v in variables.variables) {
          yield v.name.lexeme;
        }
      case FunctionDeclaration(:final name) ||
          TypeAlias(:final name) ||
          MixinDeclaration(:final name):
        yield name.lexeme;
      case ExtensionDeclaration(:final name?):
        yield name.lexeme;
      case ClassDeclaration(:final namePart, :final body):
        final owner = namePart.typeName.lexeme;
        yield owner;
        for (final member in body.members) {
          switch (member) {
            case FieldDeclaration(isStatic: true, :final fields):
              for (final field in fields.variables) {
                if (!field.name.lexeme.startsWith('_')) {
                  yield '$owner.${field.name.lexeme}';
                }
              }
            case MethodDeclaration(isStatic: true, :final name)
                when !name.lexeme.startsWith('_'):
              yield '$owner.${name.lexeme}';
            default:
              break;
          }
        }
      case EnumDeclaration(:final namePart, :final body):
        final owner = namePart.typeName.lexeme;
        yield owner;
        for (final value in body.constants) {
          if (!value.name.lexeme.startsWith('_')) {
            yield '$owner.${value.name.lexeme}';
          }
        }
      case ExtensionTypeDeclaration(:final namePart):
        yield namePart.typeName.lexeme;
    }
  }
}

String moduleOf(String path) => path.split('/').first;

final class Architecture {
  Architecture(this.sources) {
    for (final entry in sources.entries) {
      final file = entry.key;
      final module = moduleOf(file);
      final outgoing = graph[file] = {};
      final counts = modules[module] ??= {};
      for (final to in entry.value.dependencies.keys) {
        if (!sources.containsKey(to)) continue;
        outgoing.add(to);
        final target = moduleOf(to);
        if (target != module) counts[target] = (counts[target] ?? 0) + 1;
      }
    }
  }

  final Map<String, Source> sources;
  final graph = <String, Set<String>>{};
  final modules = <String, Map<String, int>>{};

  /// Traverse every import, export, part and conditional branch. Keep the
  /// original view RPC as a separately callable protocol binding, without
  /// invoking it at startup or silently dropping it from the API contract.
  static const supplemental = {'grpc/view.dart'};
  late final Set<String> reachable = _closure(const ['main.dart']);
  late final List<String> detached =
      graph.keys.where((path) => !reachable.contains(path)).toList()..sort();
  Set<String> _closure(Iterable<String> roots) {
    final work = roots.toList();
    final seen = <String>{};
    while (work.isNotEmpty) {
      final item = work.removeLast();
      final next = graph[item];
      if (next != null && seen.add(item)) work.addAll(next);
    }
    return seen;
  }

  late final cycles = cyclesOf(graph);
  late final features = ModuleGraph('features', graph);
  late final pages = ModuleGraph('pages', graph);

  late final mutual = [
    for (final MapEntry(key: from, value: deps) in graph.entries)
      for (final to in deps)
        if (from.compareTo(to) < 0 && graph[to]!.contains(from)) [from, to],
  ];

  static const _models = {'models', 'models_new'};

  // Check the whole dependency closure, including helper libraries and exports.
  // Stop at the first prohibited edge so a mistake reports its actual source.
  Iterable<String> _modelViolations() sync* {
    final work = sources.keys
        .where((f) => _models.contains(moduleOf(f)))
        .toList();
    final seen = <String>{};
    while (work.isNotEmpty) {
      final file = work.removeLast();
      if (!seen.add(file)) continue;
      for (final target in sources[file]!.dependencies.keys) {
        final destination = moduleOf(target);
        if (_models.contains(destination) ||
            const {'domain', 'utils'}.contains(destination) ||
            target == 'i18n/strings.dart') {
          if (sources.containsKey(target)) work.add(target);
          continue;
        }
        if (target.startsWith('grpc/bilibili/') ||
            const {
              'package:collection',
              'package:fixnum',
              'package:hive_ce',
              'package:meta',
              'package:path',
            }.contains(destination) ||
            const {
              'dart:async',
              'dart:collection',
              'dart:convert',
              'dart:math',
              'dart:typed_data',
              'dart:ui',
              'package:flutter/foundation.dart',
            }.contains(target) ||
            file == 'i18n/strings.dart' &&
                target == 'package:flutter/services.dart') {
          continue;
        }
        yield 'Models cannot import presentation or application services: $file -> $target';
      }
    }
  }

  static String? _featureLayer(String path) {
    final parts = path.split('/');
    return parts.length >= 4 && parts.first == 'features' ? parts[2] : null;
  }

  static bool _isPresentation(String target) {
    final destination = moduleOf(target);
    return const {
          'pages',
          'router',
          'routes',
          'design',
          'package:flutter_smart_dialog',
          'package:material_ui',
          'package:signals_flutter',
        }.contains(destination) ||
        _featureLayer(target) == 'presentation' ||
        target.startsWith('common/widgets/') ||
        destination == 'package:flutter' &&
            !const {
              'package:flutter/foundation.dart',
              'package:flutter/services.dart',
            }.contains(target);
  }

  Iterable<String> get violations sync* {
    yield* _modelViolations();
    yield* features.violations;
    yield* pages.violations;
    if (graph.containsKey('main.dart') && detached.isNotEmpty) {
      final supported = _closure(supplemental);
      for (final path in detached) {
        if (!supported.contains(path)) {
          yield 'No application entry point reaches: $path';
        }
      }
    }
    for (final MapEntry(key: file, value: src) in sources.entries) {
      final module = moduleOf(file);
      final layer = _featureLayer(file);
      if (file == 'utils/storage_pref.dart') {
        yield 'Use typed keys or a feature extension on Settings: $file';
      }
      for (final target in src.dependencies.keys) {
        if (target.startsWith('dart:')) continue;
        if (!target.startsWith('package:') &&
            !target.startsWith('grpc/bilibili/') &&
            !sources.containsKey(target)) {
          yield 'Missing dependency: $file -> $target';
        }
        final destination = moduleOf(target);
        if (destination == 'pages' &&
            !_models.contains(module) &&
            !const {'pages', 'routes'}.contains(module)) {
          yield 'Use a route or an independent component instead of importing a page: $file -> $target';
          continue;
        }
        if (destination == 'package:get') {
          yield 'Use owned state and Navigator instead of global lookups: $file -> $target';
        }
        if (target == 'main.dart' ||
            destination == 'app' && module != 'app' && file != 'main.dart') {
          yield 'Application assembly is private: $file -> $target';
        }
        if ((const {'http', 'storage'}.contains(module) ||
                const {'data', 'application'}.contains(layer)) &&
            _isPresentation(target)) {
          final name = module == 'http' ? 'HTTP' : layer ?? module;
          yield '$name cannot present UI: $file -> $target';
        }
        if (layer == 'domain' &&
            !const {
              ..._models,
              'domain',
              'package:collection',
              'package:meta',
            }.contains(destination) &&
            !(target.startsWith('features/${file.split('/')[1]}/domain/'))) {
          yield 'Feature domain violation: $file -> $target';
        }
        if (module == 'design' &&
            !target.startsWith('package:') &&
            !const {
              'design',
              'domain',
              'i18n',
              'runtime',
              'observability',
            }.contains(destination) &&
            !const {
              'platform/environment.dart',
              'models/common/theme/theme_type.dart',
            }.contains(target)) {
          yield 'Design components cannot depend on features or services: $file -> $target';
        }
        if (module == 'router' &&
            const {'http', 'grpc'}.contains(destination)) {
          yield 'Navigation needs an injected builder or resolver: $file -> $target';
        }
        final allowed = switch (module) {
          'domain' => const {'domain', 'package:collection', 'package:meta'},
          'observability' => const {'observability', 'package:flutter'},
          'runtime' => const {'runtime', 'package:flutter'},
          _ => null,
        };
        if (allowed != null && !allowed.contains(moduleOf(target))) {
          yield 'Layer violation: $file -> $target';
        }
      }
    }
    for (final cycle in cycles) {
      yield 'Dependency cycle: ${cycle.join(", ")}';
    }
  }

  Map<String, Object> report() => {
    'files': sources.length,
    'reachable': reachable.length,
    'detached': detached,
    'modules': {
      for (final MapEntry(key: name, value: counts) in modules.entries)
        name: {
          'files': sources.keys.where((s) => moduleOf(s) == name).length,
          'fanIn': modules.values.where((m) => m.containsKey(name)).length,
          'fanOut': counts.length,
          'edges': counts,
        },
    },
    'featureModules': features.report(),
    'pageModules': pages.report(),
    'mutual': mutual,
    'cycles': cycles,
    'sources': {
      for (final MapEntry(key: file, value: src) in sources.entries)
        file: {
          'symbols': src.symbols,
          'dependencies': src.dependencies.map(
            (k, v) => MapEntry(k, v.toList()),
          ),
        },
    },
  };
}

void main(List<String> args) {
  final files =
      Directory('lib')
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .map((f) => f.path.replaceAll('\\', '/').substring(4))
          .where((p) => p.endsWith('.dart') && !p.startsWith('grpc/bilibili/'))
          .toList()
        ..sort();
  final audit = ApiAudit(File('tool/contracts/bilibili.tsv').readAsLinesSync());
  final motion = MotionAudit();
  final app = Architecture({
    for (final file in files)
      file: Source(
        file,
        File('lib/$file').readAsStringSync(),
        audit: audit,
        motion: motion,
      ),
  });
  final output = File(args.isEmpty ? 'build/architecture.json' : args.single);
  output.parent.createSync(recursive: true);
  output.writeAsStringSync(
    jsonEncode({...app.report(), 'motion': motion.report()}),
  );
  stdout.writeln(
    '${files.length} files, ${app.mutual.length} mutual pairs, '
    'cyclic components ${app.cycles.map((c) => c.length).join(", ")}',
  );
  stdout.writeln(output.path);
  for (final violation
      in app.violations
          .followedBy(audit.violations)
          .followedBy(motion.violations)) {
    stderr.writeln(violation);
    exitCode = 1;
  }
}
