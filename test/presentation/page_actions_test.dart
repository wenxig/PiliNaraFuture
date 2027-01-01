import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/runtime/debounce.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class _Page extends ViewModel with ScrollOrRefreshMixin {
  @override
  final scrollController = ScrollController();
  int requests = 0;
  final scroll = Completer<void>();
  @override
  Future<void> animateToTop() => scroll.future;
  @override
  Future<void> onRefresh() async {
    requests++;
  }

  @override
  void release() {
    scrollController.dispose();
    super.release();
  }
}

void main() {
  testWidgets('actions on separate panes do not suppress each other', (
    tester,
  ) async {
    final first = _Page()..start();
    final second = _Page()..start();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    first
      ..toTopAndRefresh()
      ..toTopAndRefresh();
    second.toTopAndRefresh();
    await tester.pump();
    expect(first.requests, 1);
    expect(second.requests, 1);
  });

  testWidgets('a scroll ending after release does not launch a refresh', (
    tester,
  ) async {
    final page = _Page()..start();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView(
          controller: page.scrollController,
          children: const [SizedBox(height: 1800)],
        ),
      ),
    );
    page.scrollController.jumpTo(120);
    page.toTopAndRefresh();
    await tester.pumpWidget(const SizedBox());
    page.dispose();
    page.scroll.complete();
    await tester.pump();
    expect(page.requests, 0);
  });

  testWidgets('trailing selections do not cross panes or survive dismissal', (
    tester,
  ) async {
    final selected = <int>[];
    final a = Debouncer<int>(selected.add);
    final b = Debouncer<int>(selected.add);
    a
      ..schedule(1)
      ..schedule(2);
    b
      ..schedule(3)
      ..dispose()
      ..schedule(4);
    await tester.pump(const Duration(milliseconds: 200));
    expect(selected, [2]);
    a
      ..schedule(5)
      ..cancel();
    await tester.pump(const Duration(milliseconds: 200));
    expect(selected, [2]);
  });
}
