#!/usr/bin/env sh
set -eu

version="${1:-3.23.12}"
out_dir="${2:-downloads}"
url="https://www.openprinting.org/download/printdriver/auxfiles/HP/plugins/hplip-${version}-plugin.run"

mkdir -p "$out_dir"
curl -L -o "${out_dir}/hplip-${version}-plugin.run" "$url"
sha256sum "${out_dir}/hplip-${version}-plugin.run"
