#!/usr/bin/env bash
set -euo pipefail

# Dart 原生构建钩子跟踪整个 PATH。去掉每次 Codex 会话生成的临时工具目录，
# 保留实际工具链的路径和顺序，让 SDK 自行判断源码或环境变化。
IFS=: read -r -a entries <<< "$PATH"
stable=()
for entry in "${entries[@]}"; do
  case "$entry" in
    */.codex/tmp/arg0*/codex-arg0*|*/@openai/codex*/vendor/*/codex-path) continue ;;
  esac
  stable+=("$entry")
done
export PATH="$(IFS=:; echo "${stable[*]}")"

root="$(cd "$(dirname "$0")/.." && pwd)"
flutter="$root/.fvm/flutter_sdk/bin/flutter"
if [[ ! -x "$flutter" ]]; then
  flutter=flutter
fi
# 只对仓库固定 SDK 上的普通全量命令分批。路径、分片、调试、覆盖率和
# 机器可读报告保持 Flutter 原有语义。--standard 可强制逐文件独立进程。
if [[ ${1:-} == --no-pub && ${2:-} == --standard ]]; then
  shift 2
  exec "$flutter" test --no-pub "$@"
fi
sdk="$root/.fvm/flutter_sdk/bin/cache"
if [[ $OSTYPE == darwin* && $PWD == "$root" && -x "$sdk/dart-sdk/bin/dart" &&
      -e "$sdk/flutter.version.json" && -d test && -d .dart_tool ]]; then
  case "$*" in
    --no-pub|'--no-pub -r expanded'|'--no-pub -r compact'|\
    '--no-pub --reporter=expanded'|'--no-pub --reporter=compact')
      exec "$sdk/dart-sdk/bin/dart" tool/testing/suite.dart "$flutter" "$@"
      ;;
  esac
fi
exec "$flutter" test "$@"
