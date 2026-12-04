#!/usr/bin/env bash
# Prepara um "Android SDK" mínimo só para o Godot exportar e assinar o APK (sem Gradle):
#   <destino>/platform-tools/adb         (substituto: o Godot só confere se existe; serve para instalar no aparelho)
#   <destino>/build-tools/35.0.0/apksigner  -> MiniApkSigner (biblioteca oficial apksig)
# Uso: tools/android/preparar_sdk_minimo.sh <destino>
# Em máquinas com o Android SDK de verdade (GitHub Actions, Android Studio) isto não é necessário.
set -euo pipefail
DEST="${1:?informe a pasta de destino}"
AQUI="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$DEST/platform-tools" "$DEST/build-tools/35.0.0/lib"
# apksig recente vem empacotado no uber-apk-signer (Apache 2.0); a versão avulsa no Maven Central
# (2.3.0) não funciona com Java 17+.
JAR="$DEST/build-tools/35.0.0/lib/apksig.jar"
if [ ! -s "$JAR" ]; then
  curl -fsSL --retry 4 -o "$JAR" https://github.com/patrickfav/uber-apk-signer/releases/download/v1.3.0/uber-apk-signer-1.3.0.jar
fi
javac -d "$DEST/build-tools/35.0.0/lib" -cp "$JAR" "$AQUI/MiniApkSigner.java"
cat > "$DEST/build-tools/35.0.0/apksigner" <<'SH'
#!/usr/bin/env bash
L="$(cd "$(dirname "$0")" && pwd)/lib"
exec java -cp "$L:$L/apksig.jar" MiniApkSigner "$@"
SH
chmod +x "$DEST/build-tools/35.0.0/apksigner"
if [ ! -x "$DEST/platform-tools/adb" ]; then
  cat > "$DEST/platform-tools/adb" <<'SH'
#!/usr/bin/env bash
echo "adb substituto: instale o Android SDK platform-tools para implantar direto no aparelho." >&2
exit 1
SH
  chmod +x "$DEST/platform-tools/adb"
fi
echo "SDK mínimo pronto em $DEST"
