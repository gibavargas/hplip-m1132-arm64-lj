#!/usr/bin/env sh
set -eu

plugin="${1:-downloads/hplip-3.23.12-plugin.run}"
target="${2:-extracted/official-plugin}"

rm -rf "$target"
sh "$plugin" --noexec --target "$target"

printf '\nELF files:\n'
find "$target" -type f -name '*.so' -exec file {} \; | sort

printf '\nlj-arm64 exported symbols:\n'
if command -v nm >/dev/null 2>&1; then
    nm -D "$target/lj-arm64.so" | sort
else
    echo "nm not found"
fi
