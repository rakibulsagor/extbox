#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
if [ -z "${ANDROID_NDK_HOME:-}" ]; then
  NDK_DIR="$(ls -d "$ANDROID_HOME"/ndk/* 2>/dev/null | sort -V | tail -1 || true)"
  if [ -n "$NDK_DIR" ]; then
    export ANDROID_NDK_HOME="$NDK_DIR"
  fi
fi

cargo ndk -t arm64-v8a -t armeabi-v7a -o app/src/main/jniLibs build --release -p extbox-core

# The release profile strips symbols. Use an unstripped host build for the metadata.
cargo build -p extbox-core
cargo run -p uniffi-bindgen -- generate \
  --library target/debug/libextbox_core.so \
  --language kotlin --out-dir app/src/main/java
