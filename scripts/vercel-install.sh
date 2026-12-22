#!/usr/bin/env bash
# Vercel install step: fetch the exact Flutter SDK this project is locked to
# (Flutter 3.47.5 / Dart 3.13.4, see .metadata and pubspec.lock), verify its
# published SHA-256, then resolve Dart packages strictly from pubspec.lock.
set -euo pipefail
FLUTTER_VERSION="3.47.5"
FLUTTER_SHA256="2132e990f236f8d22e7c6314b29a191a95b10d7cbcfec9b4e2e303d996652cbb"
SDK_DIR="${FLUTTER_SDK_DIR:-$PWD/.flutter-sdk}"
if [ ! -x "$SDK_DIR/flutter/bin/flutter" ]; then
  mkdir -p "$SDK_DIR"
  archive="$SDK_DIR/flutter.tar.xz"
  curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" -o "$archive"
  echo "${FLUTTER_SHA256}  $archive" | sha256sum -c -
  tar -xf "$archive" -C "$SDK_DIR"
  rm -f "$archive"
fi
export PATH="$SDK_DIR/flutter/bin:$PATH"
git config --global --add safe.directory "$SDK_DIR/flutter" || true
flutter config --no-analytics >/dev/null
flutter --version
flutter pub get --enforce-lockfile
