#!/usr/bin/env bash
# Golem Architect geliştirme ortamı: Windows (Git Bash). tools/setup-env.sh Windows'ta buraya yönlendirir; tablet (Termux) akışı değişmez.
# Kurulanlar repo DIŞINA: Godot 4.7.2 win64 (+console) ve JDK 17 (Temurin) C:\Tools altına, Android export şablonları
# %APPDATA%\Godot\export_templates, Android SDK paketleri (build-tools 35.0.1, android-35) mevcut SDK'ya (%LOCALAPPDATA%\Android\Sdk).
# Blender, jq, gh winget ile (bu betik yalnız denetler). Çıktı: ~/.local/golem-env.sh (diğer tools/* betikleri bunu source eder).
# Tekrar çalıştırmak güvenli (kurulu olanı atlar).
set -euo pipefail

GODOT_VER="4.7.2"
TOOLS="${GOLEM_TOOLS:-/c/Tools}"
DL="$TOOLS/downloads"
JDK_URL="https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jdk/hotspot/normal/eclipse"
BUILD_TOOLS="35.0.1"
PLATFORM="android-35"
SEVENZ="/c/Program Files/7-Zip/7z.exe"
L="$HOME/.local"
mkdir -p "$L/bin" "$DL"

log() { printf '\033[1m[setup-win]\033[0m %s\n' "$*"; }
fetch() { [ -s "$2" ] || { log "indir: $1"; curl -fsSL --retry 3 -o "$2.part" "$1" && mv "$2.part" "$2"; }; }
winpath() { cygpath -m "$1"; }
[ -x "$SEVENZ" ] || { echo "7-Zip gerekli (winget install 7zip.7zip)"; exit 1; }

# --- Godot editör + console (headless için console exe) ---
GD="$TOOLS/godot/$GODOT_VER"
GB="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VER}-stable"
if [ ! -f "$GD/Godot_v${GODOT_VER}-stable_win64_console.exe" ]; then
  fetch "$GB/Godot_v${GODOT_VER}-stable_win64.exe.zip" "$DL/godot-$GODOT_VER.zip"
  mkdir -p "$GD" && "$SEVENZ" x -y -o"$(winpath "$GD")" "$DL/godot-$GODOT_VER.zip" >/dev/null
fi
GODOT_EXE="$GD/Godot_v${GODOT_VER}-stable_win64_console.exe"
TPL="$APPDATA/Godot/export_templates/${GODOT_VER}.stable"
if [ ! -f "$TPL/android_debug.apk" ]; then
  fetch "$GB/Godot_v${GODOT_VER}-stable_export_templates.tpz" "$DL/templates.tpz"
  tmp="$DL/tpl-tmp"; rm -rf "$tmp"
  "$SEVENZ" x -y -tzip -o"$(winpath "$tmp")" "$DL/templates.tpz" "templates/android*" "templates/version.txt" >/dev/null
  mkdir -p "$TPL" && mv "$tmp"/templates/* "$TPL"/ && rm -rf "$tmp" "$DL/templates.tpz"
fi
log "godot $("$GODOT_EXE" --headless --version 2>/dev/null | tail -1)"

# --- JDK 17 (CI: temurin 17) ---
JDK="$TOOLS/jdk17"
if [ ! -x "$JDK/bin/java.exe" ]; then
  if command -v winget >/dev/null; then
    winget install --id EclipseAdoptium.Temurin.17.JDK -e --silent --accept-package-agreements --accept-source-agreements --location "$(cygpath -w "$JDK")"
  else
    fetch "$JDK_URL" "$DL/jdk17.zip"; tmp="$DL/jdk-tmp"; rm -rf "$tmp"
    "$SEVENZ" x -y -o"$(winpath "$tmp")" "$DL/jdk17.zip" >/dev/null && mv "$tmp"/jdk-17* "$JDK" && rm -rf "$tmp"
  fi
fi
log "java $("$JDK/bin/java" -version 2>&1 | head -1)"

# --- Android SDK (mevcut SDK kullanılır; sdkmanager .bat noktalı virgülü böldüğü için paket dosyası) ---
SDK="${ANDROID_HOME:-$LOCALAPPDATA/Android/Sdk}"; SDK="$(cygpath -u "$SDK")"
SM="$SDK/cmdline-tools/latest/bin/sdkmanager.bat"
if [ ! -f "$SDK/build-tools/$BUILD_TOOLS/lib/apksigner.jar" ] || [ ! -d "$SDK/platforms/$PLATFORM" ]; then
  [ -f "$SM" ] || { echo "Android SDK cmdline-tools yok: $SDK (Android Studio SDK Manager ya da commandlinetools-win)"; exit 1; }
  printf 'platform-tools\nbuild-tools;%s\nplatforms;%s\n' "$BUILD_TOOLS" "$PLATFORM" > "$DL/sdk-packages.txt"
  yes | JAVA_HOME="$(winpath "$JDK")" "$SM" --licenses >/dev/null 2>&1 || true
  JAVA_HOME="$(winpath "$JDK")" "$SM" "--package_file=$(winpath "$DL/sdk-packages.txt")" >/dev/null
fi
log "adb $("$SDK/platform-tools/adb.exe" version | head -1)"

# --- python3 (Windows'ta python3 çoğu zaman Mağaza kısayoludur) ---
PY="$(command -v py >/dev/null && py -3 -c 'import sys;print(sys.executable)' 2>/dev/null | tr -d '\r' || true)"
[ -n "$PY" ] && printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "$(cygpath -u "$PY")" > "$L/bin/python3" && chmod +x "$L/bin/python3"

# --- Blender / jq / gh (winget; yalnız denetim) ---
BL="$(ls -d "/c/Program Files/Blender Foundation"/Blender*/ 2>/dev/null | sort -V | tail -1 || true)"
if [ -n "$BL" ]; then
  printf '#!/usr/bin/env bash\nexec "%sblender.exe" "$@"\n' "$BL" > "$L/bin/blender" && chmod +x "$L/bin/blender"
  log "blender $("$L/bin/blender" -b --factory-startup --python-expr 'import bpy;print(bpy.app.version_string)' 2>/dev/null | tr -d '\r' | grep -E '^[0-9]' | head -1)"
else log "blender yok: winget install BlenderFoundation.Blender"; fi
JQ="$(command -v jq 2>/dev/null || ls "$(cygpath -u "$LOCALAPPDATA")"/Microsoft/WinGet/Packages/jqlang.jq_*/jq.exe 2>/dev/null | head -1 || true)"
if [ -n "$JQ" ] && [ "$JQ" != "$L/bin/jq" ]; then printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "$JQ" > "$L/bin/jq" && chmod +x "$L/bin/jq"; fi
[ -x "$L/bin/jq" ] || command -v jq >/dev/null || log "jq yok: winget install jqlang.jq"
command -v gh >/dev/null || [ -x "/c/Program Files/GitHub CLI/gh.exe" ] || log "gh yok: winget install GitHub.cli"

# --- C derleyici (tools/terrain/bake): w64devkit (gcc, taşınabilir) C:\Tools\w64devkit; yalnız gcc kısayolu PATH'e girer ---
W64V=2.12.1
if [ ! -x /c/Tools/w64devkit/bin/gcc.exe ]; then
  log "w64devkit $W64V indiriliyor (~70 MB)"
  curl -fsSLo "$DL/w64devkit.7z.exe" "https://github.com/skeeto/w64devkit/releases/download/v$W64V/w64devkit-x64-$W64V.7z.exe"
  "$SEVENZ" x -y -o"C:/Tools" "$DL/w64devkit.7z.exe" >/dev/null
fi
printf '#!/usr/bin/env bash\nexec /c/Tools/w64devkit/bin/gcc.exe "$@"\n' > "$L/bin/gcc" && chmod +x "$L/bin/gcc"
log "gcc $("$L/bin/gcc" -dumpversion)"

# --- imza: depodaki test anahtarı ---
REPO="$(cd "$(dirname "$0")/.." && pwd)"
KS="$REPO/android/keystores/test.jks"
[ -f "$KS" ] || { echo "eksik: $KS"; exit 1; }

# --- Godot editör ayarları (%APPDATA%\Godot\editor_settings-4.7.tres) ---
ES="$APPDATA/Godot/editor_settings-${GODOT_VER%.*}.tres"
[ -f "$ES" ] || "$GODOT_EXE" --headless --editor --quit >/dev/null 2>&1 || true
setkv() {
  if [ -f "$ES" ] && grep -q "^$1 = " "$ES"; then sed -i "s|^$1 = .*|$1 = $2|" "$ES"; else
    [ -f "$ES" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$ES"
    echo "$1 = $2" >> "$ES"; fi
}
setkv 'export/android/android_sdk_path' "\"$(winpath "$SDK")\""
setkv 'export/android/java_sdk_path' "\"$(winpath "$JDK")\""
setkv 'export/android/debug_keystore' "\"$(winpath "$KS")\""
setkv 'export/android/debug_keystore_user' '"test"'
setkv 'export/android/debug_keystore_pass' '"golemtest"'
setkv 'export/android/shutdown_adb_on_exit' 'false'

# --- ortam dosyası (tablettekiyle aynı ad: tools/* betikleri değişmeden source eder) ---
cat > "$L/golem-env.sh" <<EOF
# source ~/.local/golem-env.sh   (Windows / Git Bash; tools/setup-env-windows.sh üretti)
export PATH="$L/bin:$JDK/bin:$SDK/platform-tools:/c/Program Files/GitHub CLI:$(cygpath -u "$LOCALAPPDATA")/Microsoft/WinGet/Links:\$PATH"
export JAVA_HOME="$(winpath "$JDK")" ANDROID_HOME="$(winpath "$SDK")" ANDROID_SDK_ROOT="$(winpath "$SDK")"
export GODOT="$GODOT_EXE" GODOT_GUI="$GD/Godot_v${GODOT_VER}-stable_win64.exe"
export GOLEM_PLATFORM=windows
EOF
log "tamam. Kullanım: source ~/.local/golem-env.sh"
