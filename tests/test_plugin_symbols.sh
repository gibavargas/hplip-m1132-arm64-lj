#!/usr/bin/env sh
set -eu

print_plugin="${1:-build/lj.so}"
scan_plugin="${2:-}"

nm -D "$print_plugin" | grep ' hp_init_lib$' >/dev/null
nm -D "$print_plugin" | grep ' hp_encode_bits_to_jbig$' >/dev/null

if [ -n "$scan_plugin" ]; then
    for symbol in \
        bb_open \
        bb_close \
        bb_get_parameters \
        bb_is_paper_in_adf \
        bb_start_scan \
        bb_get_image_data \
        bb_end_page \
        bb_end_scan
    do
        nm -D "$scan_plugin" | grep " $symbol\$" >/dev/null
    done
fi
