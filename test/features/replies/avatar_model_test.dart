import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/avatar_model.dart';

void main() {
  late Directory temp;
  late File target;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('avatar-install');
    target = File('${temp.path}/encoder.onnx');
  });
  tearDown(() => temp.delete(recursive: true));
  test(
    'a cancelled transfer rejects duplicates and never publishes partial bytes',
    () async {
      final started = Completer<void>();
      var calls = 0;
      final model = ReplyAvatarModel(
        location: target,
        fetch: (file, token, progress) async {
          calls++;
          await file.writeAsBytes([1, 2, 3]);
          for (var i = 1; i <= 2000; i++) {
            progress(i);
          }
          started.complete();
          await token.whenCancel;
          progress(ReplyAvatarModel.size);
        },
      );
      addTearDown(model.dispose);
      final updates = <ModelProgress?>[];
      model.progress.addListener(() => updates.add(model.progress.value));
      final pending = model.download();
      await started.future;
      await model.download();
      model.cancel();
      await pending;
      expect(calls, 1);
      expect(updates.map((v) => v?.phase), [
        ModelPhase.download,
        ModelPhase.cancel,
        null,
      ]);
      expect(model.installed.value, isFalse);
      expect(temp.listSync(), isEmpty);
    },
  );
  test(
    'verification failures leave the original intact and allow a fresh attempt',
    () async {
      await target.writeAsString('previous');
      final model = ReplyAvatarModel(
        location: target,
        fetch: (file, token, progress) async {
          await file.writeAsString('truncated');
        },
      );
      addTearDown(model.dispose);
      await expectLater(model.download(), throwsFormatException);
      expect(model.progress.value, isNull);
      model.progress.addListener(() {
        if (model.progress.value?.phase == ModelPhase.verify) model.cancel();
      });
      await model.download();
      expect(await target.readAsString(), 'previous');
      expect(temp.listSync(), hasLength(1));
      expect(model.installed.value, isFalse);
    },
  );
  test(
    'disposal cancels pending transport and ignores late progress',
    () async {
      final gate = Completer<void>();
      final model = ReplyAvatarModel(
        location: target,
        fetch: (file, token, progress) async {
          await file.writeAsString('partial');
          gate.complete();
          await token.whenCancel;
          progress(100);
        },
      );
      final transfer = model.download();
      await gate.future;
      model.dispose();
      await transfer;
      expect(temp.listSync(), isEmpty);
    },
  );
  final encoder = Platform.environment['ANTI_DEEPSEEK_TEST_ENCODER'];
  if (encoder != null) {
    test('verified release installs and cannot be removed before the worker closes', () async {
      final gate = Completer<void>();
      final model = ReplyAvatarModel(
        location: target,
        beforeRemove: () => gate.future,
        fetch: (file, token, progress) async {
          await File(encoder).copy(file.path);
          progress(ReplyAvatarModel.size);
        },
      );
      addTearDown(model.dispose);
      await model.download();
      expect(model.installed.value, isTrue);
      final pending = model.remove();
      expect(model.installed.value, isFalse);
      expect(model.progress.value?.phase, ModelPhase.remove);
      expect(target.existsSync(), isTrue);
      gate.complete();
      await pending;
      expect(temp.listSync(), isEmpty);
    });
  }
}
