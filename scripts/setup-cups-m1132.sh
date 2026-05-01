#!/usr/bin/env sh
set -eu

queue="M1132"
device_uri=""
model=""
ppd=""
set_default=0
test_page=0

usage() {
    cat <<'USAGE'
usage: setup-cups-m1132.sh [options]

Options:
  --queue NAME          CUPS queue name (default: M1132)
  --device-uri URI      Explicit CUPS device URI, for example hp:/usb/...
  --model MODEL         Explicit CUPS model from lpinfo -m
  --ppd PATH            Explicit PPD path if lpinfo -m cannot find the model
  --default             Make this queue the default printer
  --test-page           Submit a CUPS test page after creating the queue

This script expects HPLIP's hp: CUPS backend to see the printer. If automatic
USB discovery fails, run:

  /usr/lib/cups/backend/hp
  hp-makeuri BUS:DEVICE

Then pass the resulting hp:/... URI with --device-uri.
USAGE
}

need_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Missing command: $1" >&2
        exit 1
    fi
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --queue)
            queue="$2"
            shift 2
            ;;
        --device-uri)
            device_uri="$2"
            shift 2
            ;;
        --model)
            model="$2"
            shift 2
            ;;
        --ppd)
            ppd="$2"
            shift 2
            ;;
        --default)
            set_default=1
            shift
            ;;
        --test-page)
            test_page=1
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

need_command lpadmin
need_command lpinfo
need_command lpstat

if [ -z "$device_uri" ]; then
    device_uri="$(
        lpinfo -v 2>/dev/null |
        awk '
            /hp:\/.*([Mm]1132|LaserJet_Professional_M1132|laserjet_professional_m1132)/ {
                print $2
                exit
            }
        '
    )"
fi

if [ -z "$device_uri" ]; then
    echo "Could not auto-detect an hp:/ URI for the M1132." >&2
    echo "Check USB permissions, power, cable, and HPLIP backend discovery:" >&2
    echo "  /usr/lib/cups/backend/hp" >&2
    echo "  hp-probe -busb" >&2
    echo "Then rerun with --device-uri hp:/usb/..." >&2
    exit 1
fi

if [ -z "$model" ] && [ -z "$ppd" ]; then
    model="$(
        lpinfo -m 2>/dev/null |
        awk '/hp-laserjet_professional_m1132_mfp\.ppd/ { print $1; exit }'
    )"
fi

if [ -z "$model" ] && [ -z "$ppd" ]; then
    for candidate in \
        /usr/share/ppd/HP/hp-laserjet_professional_m1132_mfp.ppd.gz \
        /usr/share/ppd/hplip/HP/hp-laserjet_professional_m1132_mfp.ppd.gz \
        /usr/share/cups/model/HP/hp-laserjet_professional_m1132_mfp.ppd.gz
    do
        if [ -f "$candidate" ]; then
            ppd="$candidate"
            break
        fi
    done
fi

if [ -z "$model" ] && [ -z "$ppd" ]; then
    echo "Could not find the M1132 CUPS model/PPD." >&2
    echo "Install HPLIP printer support, then confirm:" >&2
    echo "  lpinfo -m | grep hp-laserjet_professional_m1132_mfp" >&2
    exit 1
fi

if [ -n "$model" ]; then
    lpadmin -p "$queue" -E -v "$device_uri" -m "$model"
else
    lpadmin -p "$queue" -E -v "$device_uri" -P "$ppd"
fi

cupsenable "$queue" 2>/dev/null || true
cupsaccept "$queue" 2>/dev/null || true

if [ "$set_default" = 1 ]; then
    lpadmin -d "$queue"
fi

lpstat -p "$queue" -l

if [ "$test_page" = 1 ]; then
    test_file="/usr/share/cups/data/testprint"
    if [ ! -f "$test_file" ]; then
        test_file="/usr/share/cups/data/default-testpage.pdf"
    fi
    if [ -f "$test_file" ]; then
        lp -d "$queue" "$test_file"
    else
        echo "No standard CUPS test page found; queue created without test print." >&2
    fi
fi
