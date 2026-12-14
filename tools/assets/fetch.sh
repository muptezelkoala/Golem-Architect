#!/usr/bin/env bash
# Aşama 30.5+31: download the material library sources (tools/assets/sources.json) into the cache outside git and
# verify sha256. Usage: tools/assets/fetch.sh [--lock] [NAME ...]
#   --lock   record the sha256 of downloaded files that have none yet (after tools/assets/resolve.py)
# Cache: $GOLEM_ASSET_CACHE (default ~/.cache/golem-assets/<name>/<map>.<ext>; ambientCG zips are extracted there).
set -euo pipefail
# Windows jq prints CRLF: strip the CR (names, URLs, the locked JSON).
jq() { command jq "$@" | tr -d '\r'; }
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="${GOLEM_SOURCES:-$ROOT/tools/assets/sources.json}"  # Aşama 32.3a: candidate lists use the same tool
CACHE="${GOLEM_ASSET_CACHE:-$HOME/.cache/golem-assets}"
LOCK=0; [ "${1:-}" = "--lock" ] && { LOCK=1; shift; }
ONLY="$*"
fail=0
for name in $(jq -r '.materials[].name' "$SRC"); do
  if [ -n "$ONLY" ] && ! grep -qw "$name" <<< "$ONLY"; then continue; fi
  mkdir -p "$CACHE/$name"
  for map in $(jq -r --arg n "$name" '.materials[]|select(.name==$n).files|keys[]' "$SRC"); do
    url=$(jq -r --arg n "$name" --arg m "$map" '.materials[]|select(.name==$n).files[$m].url' "$SRC")
    want=$(jq -r --arg n "$name" --arg m "$map" '.materials[]|select(.name==$n).files[$m].sha256' "$SRC")
    ext="${url##*.}"; ext="${ext%%\?*}"; [ "$map" = zip ] && ext=zip
    f="$CACHE/$name/$map.$ext"
    if [ ! -s "$f" ] || { [ -n "$want" ] && [ "$(sha256sum "$f" | cut -d' ' -f1)" != "$want" ]; }; then
      curl -fsSL -m 300 -A "asset-fetch/1.0" -o "$f.part" "$url" && mv "$f.part" "$f"
    fi
    got=$(sha256sum "$f" | cut -d' ' -f1)
    if [ -z "$want" ]; then
      if [ $LOCK = 1 ]; then
        tmp=$(mktemp); jq --arg n "$name" --arg m "$map" --arg s "$got" '(.materials[]|select(.name==$n).files[$m].sha256)=$s' "$SRC" > "$tmp" && mv "$tmp" "$SRC"
      else echo "unlocked $name/$map (run with --lock)"; fi
    elif [ "$got" != "$want" ]; then echo "SHA MISMATCH $name/$map"; fail=1; continue; fi
    if [ "$map" = zip ]; then
      python3 -I -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$f" "$CACHE/$name/zip"
    fi
  done
  echo "ok $name"
done
exit $fail
