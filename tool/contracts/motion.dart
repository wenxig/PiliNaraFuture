import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// A source inventory for review. One builder may create thousands of widgets.
/// Do not treat these call counts as a percentage of animated interactions.
final class MotionAudit extends RecursiveAstVisitor<void> {
  static const _standard = {
    'showDialog': ('design/motion/modal.dart', 'showAppDialog'),
    'showModalBottomSheet': ('design/motion/modal.dart', 'showAppSheet'),
    'DialogRoute': ('design/motion/modal.dart', 'appDialogRoute'),
    'TabController': ('design/motion/tabs.dart', 'AppTabController'),
    'DefaultTabController': ('design/motion/tabs.dart', 'AppTabs'),
    'NoDeadlineTapGestureRecognizer': (
      'common/widgets/gesture/linked_content.dart',
      'TextLinks.tap()',
    ),
    'AnimatedSize': ('design/motion/size.dart', 'MotionSize'),
  };

  static const _observed = {
    'PressTarget',
    'PressFeedback',
    'InkWell',
    'InkResponse',
    'showAppDialog',
    'showAppSheet',
    'appDialogRoute',
    'showGeneralDialog',
    'MotionSize',
    'MotionPanel',
    'AppTabController',
    'AppTabs',
    'AppRefresh',
    'ReflowGrid',
    'LoadTransition',
    'LoadView',
    'resultsSliver',
    'Reveal',
    'SpringProgress',
    'AnimatedSwitcher',
    'Hero',
    'CountTransition',
    'EntryFade',
  };

  final counts = <String, int>{};
  final manualTaps = <String, List<int>>{};
  final violations = <String>[];
  late String _file;
  late CompilationUnit _unit;

  void add(String file, CompilationUnit unit) {
    if (file.endsWith('.g.dart')) return;
    _file = file;
    _unit = unit;
    unit.accept(this);
  }

  Map<String, Object> report() => {'calls': counts, 'manualTaps': manualTaps};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'markNeedsBuild') {
      final line = _unit.lineInfo.getLocation(node.offset).lineNumber;
      violations.add(
        '$_file:$line bind state to a widget instead of markNeedsBuild',
      );
    }
    super.visitSimpleIdentifier(node);
  }

  void _check(String name, ArgumentList args) {
    if (_standard[name] case (final source, final alternative)) {
      if (_file != source) {
        final line = _unit.lineInfo.getLocation(args.offset).lineNumber;
        violations.add(
          '$_file:$line use $alternative for motion and accessibility',
        );
      }
    }
    if (_observed.contains(name)) {
      counts.update(name, (n) => n + 1, ifAbsent: () => 1);
    }
    // A purpose-built gesture may also support scale, dragging or double-tap.
    // Keep these inspectable instead of blanket-replacing the recognizer.
    if (name == 'GestureDetector' &&
        _file != 'design/press_target.dart' &&
        args.arguments.whereType<NamedArgument>().any(
          (arg) => arg.name.lexeme == 'onTap',
        )) {
      (manualTaps[_file] ??= []).add(
        _unit.lineInfo.getLocation(args.offset).lineNumber,
      );
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _check(node.methodName.name, node.argumentList);
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _check(node.constructorName.type.name.lexeme, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }
}
