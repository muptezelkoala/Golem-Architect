#!/usr/bin/env bash
# Golem Architect geliştirme ortamı (tablet: Termux → proot Ubuntu, aarch64). Tek komut: bash tools/setup-env.sh
# Her şey ~/.local altına kurulur; tekrar çalıştırmak güvenli (kurulu olanı atlar).
# Kurulanlar: Node 24, JDK 17 (Temurin), Godot 4.7.2 linux.arm64 + Android export şablonları,
# Android SDK (cmdline-tools, platform-tools, build-tools), arm64 adb (Ubuntu paketi; Google'ın adb'si x86_64),
# Blender 5 + python3-numpy (apt; PBR hattı), imza = depodaki test anahtarı (android/keystores/test.jks, CI ile aynı), Godot editör ayarları (shutdown_adb_on_exit=false). box64 gerekmez (Godot yerel arm64).
set -euo pipefail
# Windows (Git Bash / MSYS): ayrı betik (C:\Tools, %APPDATA%\Godot); bu dosyanın tablet akışı değişmez.
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) exec bash "$(dirname "$0")/setup-env-windows.sh" "$@" ;; esac

L="$HOME/.local"
GODOT_VER="4.7.2"
NODE_VER="${NODE_VER:-v24.24.0}"
JDK_URL="https://api.adoptium.net/v3/binary/latest/17/ga/linux/aarch64/jdk/hotspot/normal/eclipse"
CMDLINE_URL="https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip"
BUILD_TOOLS="35.0.1"
PLATFORM="android-35"
DL="$L/cache/downloads"
mkdir -p "$L/bin" "$DL"

log() { printf '\033[1m[setup]\033[0m %s\n' "$*"; }
fetch() { [ -s "$2" ] || { log "indir: $1"; curl -fsSL --retry 3 -o "$2.part" "$1" && mv "$2.part" "$2"; }; }

# --- Ubuntu paketlerini köksüz aç (unzip, adb ve bağımlılıkları) ---
DEBROOT="$L/debroot"
deb_extract() {
  mkdir -p "$DEBROOT" "$DL/deb"
  ( cd "$DL/deb" && apt-get download "$@" >/dev/null )
  for f in "$DL"/deb/*.deb; do dpkg-deb -x "$f" "$DEBROOT"; done
}
if ! command -v unzip >/dev/null && [ ! -x "$DEBROOT/usr/bin/unzip" ]; then
  log "unzip (deb)"; deb_extract unzip
fi
UNZIP="$(command -v unzip || echo "$DEBROOT/usr/bin/unzip")"
# jq (JSON log summaries, CLAUDE.md)
if ! command -v jq >/dev/null && [ ! -x "$DEBROOT/usr/bin/jq" ]; then
  log "jq (deb)"; deb_extract jq libjq1 libonig5
fi
if [ -x "$DEBROOT/usr/bin/jq" ]; then
  cat > "$L/bin/jq" <<EOF
#!/usr/bin/env bash
export LD_LIBRARY_PATH="$DEBROOT/usr/lib/aarch64-linux-gnu\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
exec "$DEBROOT/usr/bin/jq" "\$@"
EOF
  chmod +x "$L/bin/jq"
fi

# --- Node 24 ---
if [ ! -x "$L/node24/bin/node" ]; then
  fetch "https://nodejs.org/dist/$NODE_VER/node-$NODE_VER-linux-arm64.tar.gz" "$DL/node.tar.gz"
  mkdir -p "$L/node24" && tar -xzf "$DL/node.tar.gz" -C "$L/node24" --strip-components=1
fi
log "node $("$L/node24/bin/node" -v)"

# --- JDK 17 ---
if [ ! -x "$L/jdk17/bin/java" ]; then
  fetch "$JDK_URL" "$DL/jdk17.tar.gz"
  mkdir -p "$L/jdk17" && tar -xzf "$DL/jdk17.tar.gz" -C "$L/jdk17" --strip-components=1
fi
export JAVA_HOME="$L/jdk17" PATH="$L/jdk17/bin:$PATH"
log "java $(java -version 2>&1 | head -1)"

# --- Godot editör + şablonlar ---
GB="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VER}-stable"
if [ ! -x "$L/godot/godot" ]; then
  fetch "$GB/Godot_v${GODOT_VER}-stable_linux.arm64.zip" "$DL/godot.zip"
  mkdir -p "$L/godot" && "$UNZIP" -oq "$DL/godot.zip" -d "$L/godot"
  mv "$L/godot/Godot_v${GODOT_VER}-stable_linux.arm64" "$L/godot/godot" && chmod +x "$L/godot/godot"
fi
ln -sf "$L/godot/godot" "$L/bin/godot"
TPL="$L/share/godot/export_templates/${GODOT_VER}.stable"
if [ ! -f "$TPL/android_debug.apk" ]; then
  fetch "$GB/Godot_v${GODOT_VER}-stable_export_templates.tpz" "$DL/templates.tpz"
  mkdir -p "$TPL" && tmp="$(mktemp -d)" && "$UNZIP" -oq "$DL/templates.tpz" 'templates/android*' 'templates/version.txt' -d "$tmp"
  mv "$tmp"/templates/* "$TPL"/ && rm -rf "$tmp" "$DL/templates.tpz"
fi
log "godot $("$L/godot/godot" --headless --version 2>/dev/null | tail -1)"

# --- Android SDK ---
SDK="$L/android-sdk"
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  fetch "$CMDLINE_URL" "$DL/cmdline-tools.zip"
  mkdir -p "$SDK/cmdline-tools" && tmp="$(mktemp -d)" && "$UNZIP" -oq "$DL/cmdline-tools.zip" -d "$tmp"
  rm -rf "$SDK/cmdline-tools/latest" && mv "$tmp/cmdline-tools" "$SDK/cmdline-tools/latest" && rm -rf "$tmp"
fi
if [ ! -f "$SDK/build-tools/$BUILD_TOOLS/lib/apksigner.jar" ]; then
  yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$SDK" --licenses >/dev/null || true
  "$SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$SDK" "platform-tools" "build-tools;$BUILD_TOOLS" "platforms;$PLATFORM" >/dev/null
fi
# Google platform-tools/build-tools ikilileri x86_64: adb'yi arm64 Ubuntu paketiyle değiştir (Godot bu yolu çağırır).
if [ ! -x "$DEBROOT/usr/lib/android-sdk/platform-tools/adb" ] && [ ! -x "$DEBROOT/usr/bin/adb" ]; then
  log "adb arm64 (deb)"
  deb_extract adb android-libbase android-libboringssl android-libcutils android-liblog android-libziparchive libbrotli1 liblz4-1 libzstd1 libbsd0 libmd0 libprotobuf32t64 libusb-1.0-0
fi
ADB_REAL="$(ls "$DEBROOT"/usr/lib/android-sdk/platform-tools/adb 2>/dev/null || echo "$DEBROOT/usr/bin/adb")"
cat > "$L/bin/adb" <<EOF
#!/usr/bin/env bash
export LD_LIBRARY_PATH="$DEBROOT/usr/lib/aarch64-linux-gnu/android:$DEBROOT/usr/lib/aarch64-linux-gnu:$DEBROOT/usr/lib/android-sdk/platform-tools\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
exec "$ADB_REAL" "\$@"
EOF
chmod +x "$L/bin/adb"
[ -e "$SDK/platform-tools/adb.x86_64" ] || mv "$SDK/platform-tools/adb" "$SDK/platform-tools/adb.x86_64" 2>/dev/null || true
ln -sf "$L/bin/adb" "$SDK/platform-tools/adb"
log "adb $("$L/bin/adb" version | head -1)"

# --- imza: depodaki test anahtarı (CI ile aynı; yerel/CI APK geçişinde uninstall gerekmez, CLAUDE.md kural 7) ---
REPO="$(cd "$(dirname "$0")/.." && pwd)"
KS="$REPO/android/keystores/test.jks"
[ -f "$KS" ] || { echo "eksik: $KS"; exit 1; }

# --- Godot editör ayarları (export SDK yolları, adb kapatma yok) ---
CFG="$HOME/.config/godot"
mkdir -p "$CFG"
ES="$CFG/editor_settings-${GODOT_VER%.*}.tres"
if [ ! -f "$ES" ]; then
  "$L/godot/godot" --headless --quit >/dev/null 2>&1 || true
fi
setkv() {  # setkv anahtar değer (değer .tres sözdiziminde)
  if [ -f "$ES" ] && grep -q "^$1 = " "$ES"; then sed -i "s|^$1 = .*|$1 = $2|" "$ES"; else
    [ -f "$ES" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$ES"
    echo "$1 = $2" >> "$ES"; fi
}
setkv 'export/android/android_sdk_path' "\"$SDK\""
setkv 'export/android/java_sdk_path' "\"$L/jdk17\""
setkv 'export/android/debug_keystore' "\"$KS\""
setkv 'export/android/debug_keystore_user' '"test"'
setkv 'export/android/debug_keystore_pass' '"golemtest"'
setkv 'export/android/shutdown_adb_on_exit' 'false'

# --- Blender (Aşama 28 PBR hattı: tools/art/make-pbr; Ubuntu arm64 paketi, numpy glTF dışa aktarımı için) ---
if ! command -v blender >/dev/null || ! python3 -c "import numpy" 2>/dev/null; then
  log "blender + python3-numpy (apt)"
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends blender python3-numpy >/dev/null \
    || log "blender kurulamadı (apt): tools/art/make-pbr çalışmaz, üretilmiş varlıklar repoda"
fi
command -v blender >/dev/null && log "blender $(blender -b --factory-startup --python-expr 'import bpy;print(bpy.app.version_string)' 2>/dev/null | grep -E '^[0-9]' | head -1)"

# --- ortam dosyası ---
cat > "$L/golem-env.sh" <<EOF
# source ~/.local/golem-env.sh
export PATH="$L/bin:$L/node24/bin:$L/jdk17/bin:\$PATH"
export JAVA_HOME="$L/jdk17" ANDROID_HOME="$SDK" ANDROID_SDK_ROOT="$SDK"
export GODOT="$L/godot/godot"
EOF
log "tamam. Kullanım: source ~/.local/golem-env.sh  (adb devices; bağlı değilse adb connect IP:PORT)"
