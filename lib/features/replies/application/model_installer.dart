import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/observability/performance.dart';

enum ModelJob {
  checking,
  download,
  verify,
  test,
  activate,
  remove,
  pausing,
  cancelling,
}

enum ModelIssue { network, checksum, incompatible, storage }

typedef TestModel = Future<void> Function(InstalledModel model);

/// Prepare an immutable model, without changing the model in service. The
/// library owns cancellation, cleanup, and the final pointer swap.
final class ModelInstaller {
  const ModelInstaller(this.store, this.source, this.validate);
  final ModelStore store;
  final ModelSource source;
  final TestModel validate;

  Future<InstalledModel?> prepare(
    ModelPackage package,
    CancelToken token,
    void Function(ModelJob step, int percent) show,
  ) async {
    final stage = package.stage;
    bool cancelled() => token.isCancelled;
    await store.begin(package);
    var complete = 0;
    for (final blob in package.files) {
      if (token.isCancelled) return null;
      final reusable = await appPerformance.measure(
        Operation.modelReuse,
        () => store.valid(stage, blob),
        cancelled: cancelled,
      );
      if (token.isCancelled) return null;
      appPerformance.recordCache(.reviewFile, reusable ? .hit : .miss);
      if (!reusable) {
        await store.write(stage, blob, (part) async {
          void report(int received) {
            if (token.isCancelled) return;
            final percent = (complete + received) * 100 ~/ package.bytes;
            show(ModelJob.download, percent.clamp(0, 100));
          }

          report(0);
          if (token.isCancelled) throw token.cancelError!;
          await appPerformance.measure(
            Operation.modelDownload,
            () => source.transfer(package, blob, part, token, report),
            cancelled: cancelled,
          );
          if (token.isCancelled) throw token.cancelError!;
          show(ModelJob.verify, 0);
          if (token.isCancelled) throw token.cancelError!;
          final valid = await appPerformance.measure(
            Operation.modelVerify,
            () => ModelStore.verify(part, blob),
            classify: (ok) => ok ? .success : .failed,
            cancelled: cancelled,
          );
          if (!valid) throw ModelIssue.checksum;
          if (token.isCancelled) throw token.cancelError!;
        }, keepPartial: true);
      }
      complete += blob.size;
    }
    if (token.isCancelled) return null;
    final model = store.locate(package);
    show(ModelJob.test, 0);
    if (token.isCancelled) return null;
    try {
      await appPerformance.measure(
        Operation.modelValidate,
        () => validate(model),
        cancelled: cancelled,
      );
    } catch (_) {
      throw ModelIssue.incompatible;
    }
    return token.isCancelled ? null : model;
  }
}
