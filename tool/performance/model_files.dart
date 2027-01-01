import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';

/// Reading the local application directory is opt-in. The command-line
/// alternative uses a test directory with the original release file names.
const withReviewModels = bool.fromEnvironment('BENCH_MODELS');

Future<Map<ModelBlob, File>> pinnedModelFiles({Directory? files}) async {
  final store = files == null
      ? ModelStore(
          Directory.fromUri(
            (await getApplicationSupportDirectory()).uri.resolve(
              'anti-deepseek/',
            ),
          ),
        )
      : null;
  final result = <ModelBlob, File>{};
  for (final package in bundledCatalog.values) {
    final installed = store?.locate(package);
    for (final blob in package.files) {
      result[blob] = files == null
          ? File(blob == package.graph ? installed!.graph : installed!.sidecar!)
          : File.fromUri(files.uri.resolve(blob.asset.filename));
    }
  }
  return result;
}
