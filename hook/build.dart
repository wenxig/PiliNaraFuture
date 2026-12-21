import 'package:hooks/hooks.dart';

import '../tool/grpc/generate.dart' as grpc;

void main(List<String> args) => build(args, (input, output) async {
  output.dependencies.addAll(await grpc.generate(input.packageRoot));
});
