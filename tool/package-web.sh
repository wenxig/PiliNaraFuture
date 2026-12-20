#!/usr/bin/env bash
set -euo pipefail

# Both browsers require numeric components. Stable sorts after next.N.
if [[ ! $RELEASE_VERSION =~ ^([0-9]+\.[0-9]+\.[0-9]+)(-next\.([0-9]+))?$ ]]; then
  echo "Unsupported release version: $RELEASE_VERSION" >&2
  exit 1
fi
base=${BASH_REMATCH[1]}
sequence=${BASH_REMATCH[3]}
[[ -z $sequence || $sequence -lt 65535 ]]
browser_version="$base.${sequence:-65535}"

out="$PWD/dist/release"
mkdir -p "$out"
archive() {
  local file="$out/PiliNaraFuture_${1}_${version}.zip"
  (cd "$2" && zip -qr - . -x '.last_build_id') > "$file"
  unzip -tq "$file"
}

archive web build/web
(cd packages/tampermonkey && vp build)
script="$out/PiliNaraFuture_tampermonkey_${version}.user.js"
cp packages/tampermonkey/dist/tampermonkey.user.js "$script"
grep -E '^// @version[[:space:]]+' "$script" | awk '{print $3}' | grep -Fx "$RELEASE_VERSION"

for browser in chrome firefox; do
  (cd packages/web-extension && vp build --mode "$browser")
  dir="packages/web-extension/dist/$browser"
  manifest="$dir/manifest.json"
  mv=3
  if [[ $browser == firefox ]]; then mv=2; fi
  jq -e --arg v "$browser_version" --argjson mv "$mv" \
    'select(.manifest_version == $mv) | .version = $v' "$manifest" > "$manifest.tmp"
  mv "$manifest.tmp" "$manifest"
  for file in index.html main.dart.js flutter_bootstrap.js transport.js sqlite3.wasm canvaskit/canvaskit.wasm src/background.js src/open-app.js; do
    test -s "$dir/$file" || { echo "Missing or empty: $dir/$file" >&2; exit 1; }
  done
  archive "$browser" "$dir"
done
