# CUPS Runbook For HP LaserJet Professional M1132 MFP

This is the shortest operational path for a fresh ARM64 Linux system.

## 1. Install System Packages

Debian/Ubuntu:

```sh
sudo apt-get update
sudo apt-get install cups hplip printer-driver-hpcups sane-utils build-essential libjbig-dev pkg-config curl
sudo systemctl enable --now cups
```

The installed HPLIP version must match the HP plug-in version used by this
repo's installer. Check it with:

```sh
awk '/^\[hplip\]/{h=1;next} /^\[/{h=0} h && /^version=/{print $0}' /etc/hp/hplip.conf
```

## 2. Build And Install Plug-ins

```sh
make
sudo ./scripts/install-m1132.sh --version "$(awk -F= '/^\[hplip\]/{h=1;next} /^\[/{h=0} h && /^version=/{print $2}' /etc/hp/hplip.conf)" --accept-hp-license
```

This installs:

```text
/usr/share/hplip/prnt/plugins/lj.so
/usr/share/hplip/scan/plugins/bb_marvell.so
/var/lib/hp/hplip.state
```

`/var/lib/hp/hplip.state` is required because HPLIP checks the plug-in version
before it calls `dlopen()` for print or scan plug-ins.

## 3. Create The CUPS Queue

Connect and power on the printer, then run:

```sh
sudo ./scripts/setup-cups-m1132.sh --queue M1132 --default --test-page
```

If auto-detection fails, inspect the HPLIP backend:

```sh
/usr/lib/cups/backend/hp
hp-probe -busb
hp-makeuri BUS:DEVICE
```

Then rerun with the explicit URI:

```sh
sudo ./scripts/setup-cups-m1132.sh --device-uri 'hp:/usb/HP_LaserJet_Professional_M1132_MFP?serial=SERIAL' --queue M1132
```

## 4. Verify Printing

```sh
lpstat -p M1132 -l
lpoptions -p M1132 -l
lp -d M1132 /usr/share/cups/data/testprint
```

The queue should use the `hp:` backend and the
`hp-laserjet_professional_m1132_mfp` PPD/model.

## 5. Verify Scanning

```sh
scanimage -L
scanimage -d 'hpaio:/usb/HP_LaserJet_Professional_M1132_MFP?serial=SERIAL' --format=pnm --resolution 75 > test-scan.pnm
```

If `scanimage -L` shows the device but a scan fails, run:

```sh
hp-check -t
SANE_DEBUG_HPAIO=255 scanimage -L
```
