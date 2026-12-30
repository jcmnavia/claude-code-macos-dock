#!/bin/sh
# Builds the package and prints only the diagnostics, without the compiler's long command lines.
cd "$(dirname "$0")/.." || exit 1
swift build "$@" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "(error|warning):|Build complete|Build failed" | grep -vE "^error: SwiftCompile|^/Applications/" | cut -c1-400 | awk '!seen[$0]++'
