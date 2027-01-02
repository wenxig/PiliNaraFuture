import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/window.dart';

void main() {
  late WindowPlayback window;
  late Completer<PausePermission?> paused;
  late int pauses;
  late int resumes;
  final errors = <Type>[];
  setUp(() {
    paused = Completer<PausePermission?>();
    pauses = resumes = 0;
    errors.clear();
    window = WindowPlayback(
      pause: () {
        pauses++;
        return paused.future;
      },
      resume: () async {
        resumes++;
      },
      onError: errors.add,
    );
  });

  test('a tray hide and native minimize share one pause, even on an immediate restore', () async {
    window
      ..hide()
      ..hide();
    final showing = window.show();
    await window.show();
    expect(pauses, 1);
    expect(resumes, 0);
    paused.complete(() => true);
    await showing;
    expect(resumes, 1);
    await window.show();
    expect(resumes, 1);
  });

  test('hiding again while restoring defers until the final restore', () async {
    window.hide();
    final showing = window.show();
    window.hide();
    paused.complete(() => true);
    await showing;
    expect(resumes, 0);
    await window.show();
    expect(pauses, 1);
    expect(resumes, 1);
  });

  test('manually paused, superseded and failed players stay paused', () async {
    window.hide();
    paused.complete();
    await window.show();
    paused = Completer();
    window.hide();
    paused.complete(() => false);
    await window.show();
    paused = Completer();
    window.hide();
    paused.completeError(StateError('decoder failed'));
    await window.show();
    expect(resumes, 0);
    expect(errors, [StateError]);
  });

  test(
    'closing the app or disabling the setting cancels an outstanding restore',
    () async {
      window.hide();
      final showing = window.show();
      window.cancel();
      paused.complete(() => true);
      await showing;
      expect(resumes, 0);
    },
  );
}
