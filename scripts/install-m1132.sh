#!/usr/bin/env sh
set -eu

version="3.23.12"
hplip_home="/usr/share/hplip"
accept_hp_license=0
plugin_run=""
state_file="/var/lib/hp/hplip.state"
config_file="/etc/hp/hplip.conf"

usage() {
    cat <<'USAGE'
usage: install-m1132.sh [options]

Options:
  --version VERSION          HPLIP/plugin version to download (default: 3.23.12)
  --hplip-home PATH          HPLIP home directory (default: /usr/share/hplip)
  --plugin-run PATH          Use an already downloaded hplip-*-plugin.run
  --state-file PATH          HPLIP plugin state file (default: /var/lib/hp/hplip.state)
  --config-file PATH         HPLIP config file (default: /etc/hp/hplip.conf)
  --accept-hp-license        Required to install HP's proprietary scan plug-in

This installs:
  - build/lj.so to prnt/plugins/lj.so (MIT, built by this repo)
  - bb_marvell-arm64.so from HP's plug-in archive to scan/plugins/bb_marvell.so

HP's scan plug-in is downloaded/extracted locally and is not redistributed by
this repository.
USAGE
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --version)
            version="$2"
            shift 2
            ;;
        --hplip-home)
            hplip_home="$2"
            shift 2
            ;;
        --plugin-run)
            plugin_run="$2"
            shift 2
            ;;
        --state-file)
            state_file="$2"
            shift 2
            ;;
        --config-file)
            config_file="$2"
            shift 2
            ;;
        --accept-hp-license)
            accept_hp_license=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [ "$accept_hp_license" != 1 ]; then
    echo "Refusing to install HP's scan plug-in without --accept-hp-license." >&2
    echo "Read the HP plug-in license in the downloaded archive before accepting." >&2
    exit 2
fi

if [ ! -f build/lj.so ]; then
    echo "build/lj.so not found; run make first." >&2
    exit 1
fi

if [ ! -f "$config_file" ]; then
    echo "$config_file not found. Install the matching HPLIP package first." >&2
    exit 1
fi

hplip_version="$(
    awk '
        /^\[hplip\]/ { in_hplip=1; next }
        /^\[/ { in_hplip=0 }
        in_hplip && /^[[:space:]]*version[[:space:]]*=/ {
            sub(/^[^=]*=[[:space:]]*/, "", $0)
            print $0
            exit
        }
    ' "$config_file"
)"

if [ -z "$hplip_version" ]; then
    echo "Could not read [hplip] version from $config_file." >&2
    exit 1
fi

if [ "$hplip_version" != "$version" ]; then
    echo "HPLIP version mismatch: installed=$hplip_version plugin=$version" >&2
    echo "Use --version $hplip_version or install matching HPLIP/plugin versions." >&2
    exit 1
fi

mkdir -p downloads extracted

if [ -z "$plugin_run" ]; then
    plugin_run="downloads/hplip-${version}-plugin.run"
    if [ ! -f "$plugin_run" ]; then
        ./scripts/download-hplip-plugin.sh "$version" downloads
    fi
fi

extract_dir="extracted/hplip-${version}-plugin"
rm -rf "$extract_dir"
sh "$plugin_run" --noexec --target "$extract_dir"

if [ ! -f "$extract_dir/bb_marvell-arm64.so" ]; then
    echo "bb_marvell-arm64.so not found in $plugin_run." >&2
    exit 1
fi

install -d "$hplip_home/prnt/plugins" "$hplip_home/scan/plugins"
install -m 0755 build/lj.so "$hplip_home/prnt/plugins/lj.so"
install -m 0755 "$extract_dir/bb_marvell-arm64.so" "$hplip_home/scan/plugins/bb_marvell.so"

install -d "$(dirname "$state_file")"
cat > "$state_file" <<EOF
[plugin]
installed=1
eula=1
version=$hplip_version
EOF
chmod 0644 "$state_file"

echo "Installed print plug-in: $hplip_home/prnt/plugins/lj.so"
echo "Installed scan plug-in:  $hplip_home/scan/plugins/bb_marvell.so"
echo "Updated HPLIP state:     $state_file"
