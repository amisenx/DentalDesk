#!/bin/bash
# Build a Debian/Ubuntu package that installs DentalDesk under /opt/dentaldesk.
# The package contains the Flutter desktop client, the Spring Boot server,
# and a private Java 17 runtime, so the target machine does not need Flutter,
# Maven, or a JDK.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="1.0.0"
ARCH="amd64"
CACHE="${ROOT}/.runtime/packaging"
STAGE="${CACHE}/stage"
JRE_TGZ="${CACHE}/temurin17-jre-linux-x64.tar.gz"
JRE_URL="https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jre/hotspot/normal/eclipse?project=jdk"
OUT="${ROOT}/dist/dentaldesk_${VERSION}_${ARCH}.deb"

mkdir -p "$CACHE" "${ROOT}/dist"

echo "== Backend jar =="
if [[ ! -f "${ROOT}/target/DentalDesk-0.0.1-SNAPSHOT.jar" || "${REBUILD:-0}" == 1 ]]; then
  (cd "$ROOT" && mvn -q -DskipTests package)
fi
JAR="${ROOT}/target/DentalDesk-0.0.1-SNAPSHOT.jar"
if ! unzip -p "$JAR" META-INF/MANIFEST.MF | grep -q 'Start-Class: ir.dentaldesk.DentalDeskApplication'; then
  echo "Expected a Spring Boot fat jar at $JAR" >&2
  exit 1
fi

echo "== Flutter Linux release =="
BUNDLE="${ROOT}/client/build/linux/x64/release/bundle"
if [[ ! -x "${BUNDLE}/dentaldesk" || "${REBUILD:-0}" == 1 ]]; then
  if command -v flutter >/dev/null 2>&1; then
    FLUTTER=flutter
  elif [[ -x /home/amirh-dev/development/flutter/bin/flutter ]]; then
    FLUTTER=/home/amirh-dev/development/flutter/bin/flutter
  else
    echo "flutter was not found on PATH." >&2
    exit 1
  fi
  (cd "${ROOT}/client" && "$FLUTTER" build linux --release)
fi

echo "== Private Java runtime =="
if [[ ! -f "$JRE_TGZ" ]]; then
  curl -fL --retry 3 -o "$JRE_TGZ" "$JRE_URL"
fi
rm -rf "${CACHE}/jre-src" "${CACHE}/jre"
mkdir -p "${CACHE}/jre-src"
tar -xzf "$JRE_TGZ" -C "${CACHE}/jre-src"
JRE_HOME="$(find "${CACHE}/jre-src" -mindepth 1 -maxdepth 1 -type d | head -1)"
if [[ ! -x "${JRE_HOME}/bin/java" ]]; then
  echo "Downloaded archive did not contain a JRE." >&2
  exit 1
fi
mv "$JRE_HOME" "${CACHE}/jre"

echo "== Assemble package tree =="
rm -rf "$STAGE"
mkdir -p \
  "$STAGE/DEBIAN" \
  "$STAGE/opt/dentaldesk/bin" \
  "$STAGE/opt/dentaldesk/backend" \
  "$STAGE/opt/dentaldesk/client" \
  "$STAGE/usr/bin" \
  "$STAGE/usr/share/applications" \
  "$STAGE/usr/share/icons/hicolor/512x512/apps"

install -m 0755 "${ROOT}/packaging/linux/launcher.sh" "$STAGE/opt/dentaldesk/bin/dentaldesk"
install -m 0644 "$JAR" "$STAGE/opt/dentaldesk/backend/dentaldesk.jar"
cp -a "$BUNDLE/." "$STAGE/opt/dentaldesk/client/"
cp -a "${CACHE}/jre/." "$STAGE/opt/dentaldesk/jre/"
chmod 0755 "$STAGE/opt/dentaldesk/client/dentaldesk" "$STAGE/opt/dentaldesk/jre/bin/java"

ln -s /opt/dentaldesk/bin/dentaldesk "$STAGE/usr/bin/dentaldesk"
install -m 0755 "${ROOT}/packaging/linux/uninstall.sh" "$STAGE/usr/bin/dentaldesk-uninstall"
install -m 0644 "${ROOT}/packaging/linux/dentaldesk.desktop" \
  "$STAGE/usr/share/applications/com.example.dentaldesk.desktop"
install -m 0644 "${ROOT}/client/assets/icon/app_icon.png" \
  "$STAGE/usr/share/icons/hicolor/512x512/apps/dentaldesk.png"

install -m 0755 "${ROOT}/packaging/linux/postinst" "$STAGE/DEBIAN/postinst"
install -m 0755 "${ROOT}/packaging/linux/postrm" "$STAGE/DEBIAN/postrm"

INSTALLED_SIZE="$(du -sk "$STAGE/opt" "$STAGE/usr" | awk '{s+=$1} END {print s}')"
cat >"$STAGE/DEBIAN/control" <<EOF
Package: dentaldesk
Version: ${VERSION}
Section: misc
Priority: optional
Architecture: ${ARCH}
Maintainer: DentalDesk <noreply@dentaldesk.local>
Installed-Size: ${INSTALLED_SIZE}
Depends: bash, libgtk-3-0t64 | libgtk-3-0, libblkid1, liblzma5
Homepage: https://github.com/AmirHo3ein-Khan/DentalDesk
Description: Dental clinic management desktop application
 DentalDesk installs the clinic application and its local server.
 No separate database, JDK, or development tools are required.
 Clinic data is stored in each user's home directory.
EOF

(
  cd "$STAGE"
  find . -type f ! -path './DEBIAN/*' -printf '%P\0' | sort -z | xargs -0 md5sum > DEBIAN/md5sums
)

rm -f "$OUT"
dpkg-deb --root-owner-group --build "$STAGE" "$OUT"
install -m 0755 "${ROOT}/packaging/linux/uninstall.sh" "${ROOT}/linux/uninstall.sh"
echo "Built $OUT"
echo "Built ${ROOT}/linux/uninstall.sh"
