import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

typedef _Contract = ({String verb, String url, String source});

/// Offline review boundary. Keep the old wire addresses fixed even when
/// moving endpoint declarations and callers between features.
final class ApiAudit {
  ApiAudit(Iterable<String> manifest) {
    for (final line in manifest) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final fields = line.split('\t');
      if (fields case [final name, final verb, final url, final source]) {
        final uri = Uri.tryParse(url);
        if (contracts.containsKey(name) ||
            !const {
              'GET',
              'POST',
              'DELETE',
              'PUT',
              'PATCH',
              'HEAD',
              '-',
            }.contains(verb) ||
            uri == null ||
            uri.scheme != 'https' ||
            !uri.host.endsWith('.bilibili.com') ||
            uri.userInfo.isNotEmpty ||
            uri.hasFragment ||
            source != 'legacy' && !RegExp(r'^[1-9]\d*e0$').hasMatch(source)) {
          throw FormatException('Invalid Bilibili contract for $name');
        }
        contracts[name] = (verb: verb, url: url, source: source);
      } else {
        throw const FormatException(
          'Expected name, verb, URL and Apifox reference',
        );
      }
    }
  }

  final contracts = <String, _Contract>{};
  final _declarations = <String, Expression>{};
  final _requests = _Requests();

  void add(String file, CompilationUnit unit) {
    final owner = switch (file) {
      'http/api.dart' => 'Api',
      'http/constants.dart' => 'HttpString',
      _ => null,
    };
    if (owner == null) {
      _requests.file = file;
      unit.accept(_requests);
      return;
    }
    for (final cls in unit.declarations.whereType<ClassDeclaration>()) {
      if (cls.namePart.typeName.lexeme != owner) continue;
      for (final member in cls.body.members.whereType<FieldDeclaration>()) {
        for (final field in member.fields.variables) {
          if (field.initializer case final expression?) {
            _declarations['$owner.${field.name.lexeme}'] = expression;
          }
        }
      }
    }
  }

  String _resolve(String name, Set<String> seen) {
    if (!seen.add(name)) throw FormatException('Circular definition $name');
    final expression = _declarations[name];
    if (expression is SimpleStringLiteral) return expression.value;
    if (expression is StringInterpolation) {
      return expression.elements.map((part) {
        if (part is InterpolationString) return part.value;
        final ref = (part as InterpolationExpression).expression.toSource();
        return _resolve(ref.startsWith('_') ? 'Api.$ref' : ref, {...seen});
      }).join();
    }
    throw FormatException('Unsupported endpoint expression in $name');
  }

  Iterable<String> get violations sync* {
    final registered = <String>{};
    final base = Uri.parse(_resolve('HttpString.apiBaseUrl', {}));
    for (final key in _declarations.keys) {
      if (!key.startsWith('Api.') || key.startsWith('Api._')) continue;
      final name = key.substring(4);
      final actual = base.resolve(_resolve(key, {})).toString();
      if (contracts[name]?.url != actual) {
        yield 'New or changed $key requires an Apifox contract';
      }
      registered.add(name);
    }
    for (final name in contracts.keys.where(
      (name) => !registered.contains(name),
    )) {
      yield 'Missing endpoint Api.$name';
    }
    yield* _requests.problems;
    for (final (file, host) in _requests.hosts) {
      if (_declarations.containsKey(host) &&
          _Requests._literal.hasMatch('${_resolve(host, {})}/')) {
        yield '$file: declare Bilibili requests in Api';
      }
    }
    for (final (file, verb, name) in _requests.calls) {
      final expected = contracts[name]?.verb;
      if (expected != verb) {
        yield '$file: Api.$name uses $verb, expected $expected';
      }
    }
  }
}

final class _Requests extends RecursiveAstVisitor<void> {
  late String file;
  final problems = <String>[];
  final calls = <(String, String, String)>{};
  final hosts = <(String, String)>{};
  static const _methods = {
    'get',
    'post',
    'patch',
    'delete',
    'head',
    'put',
    'request',
  };
  static final _literal = RegExp(
    r'^(?:https?://(?:[\w-]+\.)*bilibili\.com/|/(?:x|xlive|pgc|pugv)/)',
  );

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final method = node.methodName.name;
    final args = node.argumentList.arguments;
    if (_methods.contains(method) && args.isNotEmpty) {
      final endpoints = _Endpoints();
      args.first.accept(endpoints);
      for (final name in endpoints.names) {
        calls.add((file, method.toUpperCase(), name));
      }
      for (final host in endpoints.hosts) {
        hosts.add((file, host));
      }
      if (endpoints.literals.any(_literal.hasMatch)) {
        problems.add('$file: declare Bilibili requests in Api');
      }
    }
    super.visitMethodInvocation(node);
  }
}

/// Follow conditionals and query interpolation while ignoring comments.
final class _Endpoints extends RecursiveAstVisitor<void> {
  final names = <String>{};
  final literals = <String>{};
  final hosts = <String>{};

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.prefix.name == 'Api') names.add(node.identifier.name);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) =>
      literals.add(node.value);
  @override
  void visitStringInterpolation(StringInterpolation node) {
    final start = node.elements.first;
    if (start is InterpolationString) literals.add(start.value);
    // Inspect the origin only. Query parameters may contain a callback
    // URL and cannot change the destination of a declared request.
    if (node.elements case [
      InterpolationString(value: ''),
      InterpolationExpression(:final expression),
      ...,
    ]) {
      final name = expression.toSource();
      if (name.startsWith('HttpString.')) hosts.add(name);
    }
    super.visitStringInterpolation(node);
  }
}
