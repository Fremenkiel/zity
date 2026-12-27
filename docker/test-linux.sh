#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Include uncommitted changes, but never reuse host build caches or outputs.
# Build a writable copy so the source mount can remain read-only.
tar -C /source \
    --exclude='./.git' --exclude='./.zig-cache' --exclude='./zig-out' \
    -cf - . | tar -C "$work" -xf -
cd "$work"

zig version
zig build
zig build test -Dtests=true --summary all
zig build -Drelease=true
zig build test -Dtests=true -Drelease=true --summary all
