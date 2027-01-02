import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

import 'runtime.dart';

void main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  await const RustBuilder(
    assetName: 'anti_deepseek.dart',
    extraCargoBuildArgs: ['--locked'],
  ).run(input: input, output: output);
  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'src/runtime.dart',
      linkMode: DynamicLoadingBundled(),
      file: await runtime(input),
    ),
  );
});
