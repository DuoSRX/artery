#!/bin/sh
# Install the pinned Blood toolchain for macOS arm64 into ~/.blood with SHA-256 verification.
set -eu

BLOOD_VERSION="${BLOOD_VERSION:-0.0.23}"
BLOOD_SHA256="${BLOOD_SHA256:-f211878a859e2c230a952092a10b07979783afc18d68ab321f4ea927c3e34355}"
ROOT="$HOME/.blood"
DEST="$ROOT/toolchains/v$BLOOD_VERSION"
URL="https://github.com/anomalyco/blood/releases/download/v$BLOOD_VERSION/blood-$BLOOD_VERSION-macos-arm64.tar.gz"

mkdir -p "$ROOT/bin"

if [ ! -x "$DEST/blood" ]; then
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/blood-install.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT

    archive="$tmp/blood-$BLOOD_VERSION-macos-arm64.tar.gz"
    echo "Downloading Blood v$BLOOD_VERSION..."
    curl -fsSL "$URL" -o "$archive"
    printf '%s  %s\n' "$BLOOD_SHA256" "$archive" | shasum -a 256 -c -

    mkdir -p "$tmp/unpack"
    tar -xzf "$archive" -C "$tmp/unpack"
    mkdir -p "$ROOT/toolchains"
    rm -rf "$DEST"
    mv "$tmp/unpack" "$DEST"
fi

ln -sfn "toolchains/v$BLOOD_VERSION" "$ROOT/default"
ln -sfn "../default/blood" "$ROOT/bin/blood"
if [ -x "$DEST/blood-dev" ]; then
    ln -sfn "../default/blood-dev" "$ROOT/bin/blood-dev"
fi

"$ROOT/bin/blood" --version
