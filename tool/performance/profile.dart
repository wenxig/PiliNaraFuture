// Both workloads in one desktop binary, so comparisons share the same build.
import 'dart:io';

import '../full_danmaku_benchmark.dart' as danmaku;
import 'scroll.dart' as scroll;

Future<void> main() => Platform.environment.containsKey('DM_BENCH_DIR')
    ? danmaku.main()
    : scroll.main();
