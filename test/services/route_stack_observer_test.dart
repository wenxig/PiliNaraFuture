import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';

final class _Page extends RouteSettings implements AppPageSettings {
  _Page(this.input) : super(name: input.id.legacy);
  @override
  final RouteInput input;
}

PageRoute<void> _page(RouteId id) => MaterialPageRoute<void>(
  settings: _Page(RouteInput(id)),
  builder: (_) => const SizedBox.shrink(),
);

void main() {
  test('read playback neighbors before or after a pop, even after nested replacements', () {
    final stack = RouteStackObserver();
    final root = _page(.root);
    final video = _page(.videoV);
    final room = _page(.liveRoom);
    stack
      ..didPush(root, null)
      ..didPush(video, root)
      ..didPush(room, video);
    expect(stack.currentPage, RouteId.liveRoom);
    expect(stack.afterPop(room), RouteId.videoV);
    expect(
      stack.allowsMiniPlayer(owner: room, popping: true, manual: false),
      isFalse,
    );
    expect(
      stack.allowsMiniPlayer(owner: video, popping: false, manual: false),
      isFalse,
    );
    final search = _page(.search);
    stack.didReplace(newRoute: search, oldRoute: video);
    expect(stack.afterPop(room), RouteId.search);
    expect(
      stack.allowsMiniPlayer(owner: room, popping: true, manual: false),
      isTrue,
    );
    stack.didRemove(search, root);
    expect(stack.afterPop(room), RouteId.root);
    stack.didPop(room, root);
    expect(stack.afterPop(room), RouteId.root);
  });
  test(
    'audio suppresses automatic PiP, unrelated prefixes do not match a player',
    () {
      final stack = RouteStackObserver();
      final audio = _page(.audio);
      final video = _page(.videoV);
      stack
        ..didPush(video, null)
        ..didPush(audio, video);
      expect(
        stack.allowsMiniPlayer(owner: video, popping: false, manual: false),
        isFalse,
      );
      final sibling = MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/videoWeb'),
        builder: (_) => const SizedBox.shrink(),
      );
      stack.didReplace(newRoute: sibling, oldRoute: audio);
      expect(stack.currentPage, isNull);
      expect(
        stack.allowsMiniPlayer(owner: video, popping: false, manual: false),
        isTrue,
      );
    },
  );
  testWidgets(
    'dialogs cover a page without replacing its address and parameters',
    (tester) async {
      final stack = RouteStackObserver();
      const input = RouteInput(RouteId.member, params: {'mid': '321'});
      await tester.pumpWidget(
        MaterialApp(navigatorObservers: [stack], home: const SizedBox.shrink()),
      );
      final navigator = stack.navigator!
        ..push(
          MaterialPageRoute<void>(
            settings: _Page(input),
            builder: (_) => const SizedBox.shrink(),
          ),
        );
      await tester.pumpAndSettle();
      expect(RouteStackObserver.inputOf(stack.topRoute?.settings)?.params, {
        'mid': '321',
      });
      showDialog<void>(
        context: navigator.overlay!.context,
        builder: (_) => const AlertDialog(title: Text('Test')),
      );
      await tester.pumpAndSettle();
      expect(stack.currentPage, RouteId.member);
      expect(stack.exposedPage, isNull);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(stack.exposedPage, RouteId.member);
    },
  );
}
