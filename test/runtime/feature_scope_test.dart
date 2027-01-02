import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/runtime/feature_scope.dart';

class _Session {
  _Session();
}

class _Consumer extends StatefulWidget {
  const _Consumer({required this.started, required this.watched});
  final ValueChanged<_Session> started;
  final ValueChanged<_Session> watched;
  @override
  State<_Consumer> createState() => _ConsumerState();
}

class _ConsumerState extends State<_Consumer> {
  @override
  void initState() {
    super.initState();
    widget.started(context.readFeature());
  }

  @override
  Widget build(BuildContext context) {
    widget.watched(context.watchFeature());
    return const SizedBox();
  }
}

void main() {
  testWidgets(
    'reads the closest instance in initState and tracks only identity changes',
    (tester) async {
      final visits = <_Session>[];
      final watched = <_Session>[];
      final consumer = _Consumer(started: visits.add, watched: watched.add);
      final first = _Session(), second = _Session();
      Future<void> draw(_Session active) => tester.pumpWidget(
        FeatureScope(
          value: _Session(),
          child: FeatureScope(value: active, child: consumer),
        ),
      );
      await draw(first);
      await draw(first);
      await draw(second);
      expect(visits, [first]);
      expect(watched, [first, second]);
      final context = tester.element(find.byType(_Consumer));
      expect(context.maybeReadFeature<String>(), isNull);
      expect(() => context.readFeature<String>(), throwsFlutterError);
    },
  );

  testWidgets(
    'siblings of the same type do not leak across routes or windows',
    (tester) async {
      final a = _Session(), b = _Session();
      final sessions = <_Session>[];
      await tester.pumpWidget(
        Stack(
          textDirection: TextDirection.ltr,
          children: [
            for (final session in [a, b])
              FeatureScope(
                value: session,
                child: Builder(
                  builder: (context) {
                    sessions.add(context.readFeature());
                    return const SizedBox();
                  },
                ),
              ),
          ],
        ),
      );
      expect(sessions, [a, b]);
    },
  );
}
