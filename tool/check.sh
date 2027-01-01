#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
if [[ -x .fvm/flutter_sdk/bin/dart ]]; then
  export PATH="$PWD/.fvm/flutter_sdk/bin:$PATH"
fi

# The generated bindings are ignored by Git. Make them available to the
# analyzer on a fresh checkout, before any Flutter build hooks run.
dart --packages=.dart_tool/package_config.json tool/grpc/generate.dart
dart tool/settings/check.dart
dart tool/check_routes.dart
dart tool/check_build.dart

# Generated Dart is validated by its generator above. Include new, untracked
# source files locally while omitting files just deleted by the developer.
git ls-files -z --cached --others --exclude-standard -- '*.dart' \
  ':!**/*.g.dart' ':!lib/app/pages.dart' ':!lib/router/contracts.dart' \
  ':!lib/router/route_id.dart' ':!lib/router/targets.dart' \
  ':!lib/utils/storage_key.dart' |
  while IFS= read -r -d '' file; do
    if [[ -f "$file" ]]; then printf '%s\0' "$file"; fi
  done | xargs -0 dart format --output=none --set-exit-if-changed
dart analyze --fatal-infos
dart tool/check_architecture.dart

if [[ ${1:-} == --native ]]; then
  (
    cd packages/anti_deepseek/rust
    cargo fmt --all -- --check
    cargo clippy --locked --all-targets -- -D warnings
    cargo test --locked
  )
fi
