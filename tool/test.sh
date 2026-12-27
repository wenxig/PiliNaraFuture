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
exec "$flutter" test "$@"
