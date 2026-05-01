# hplip-m1132-arm64-lj

Open print plug-in plus a functional install flow for the HPLIP plug-ins used
by the HP LaserJet Professional M1132 MFP (`LJZjsMono` print,
`MARVELL2` scan). It builds on aarch64 Linux and installs the files HPLIP
resolves at runtime.

This repo is MIT licensed. It does not redistribute HP's proprietary HPLIP
plug-in or firmware files.

## What was found

The official `hplip-3.23.12-plugin.run` archive already includes
`lj-arm64.so` and `bb_marvell-arm64.so`. For systems where using HP's binary
plug-in is acceptable, the shortest route is to install the official plug-in
that matches the installed HPLIP version.

For systems that need a locally built open print component, this project
provides a small `lj.so` replacement that uses the system JBIG library. For
digitalization/scanning, the repo installs HP's `bb_marvell-arm64.so` from the
official archive because that low-level Marvell scanner protocol is proprietary
and the HP plug-in license restricts modification and disassembly.

## Build with Docker

```sh
docker build --platform linux/arm64 -t hplip-m1132-arm64-lj .
```

To copy the built plug-in out:

```sh
container="$(docker create hplip-m1132-arm64-lj)"
docker cp "$container:/work/build/lj.so" ./lj.so
docker rm "$container"
```

## Build on arm64 Linux

```sh
sudo apt-get install cups hplip printer-driver-hpcups sane-utils build-essential libjbig-dev pkg-config curl
make
make test
```

HPLIP normally looks for print plug-ins below:

```text
/usr/share/hplip/prnt/plugins/lj.so
```

Confirm your local path in `/etc/hp/hplip.conf` under `[dirs] home`.

## Install Printing And Scanning For M1132

This installs the MIT `lj.so` built by this repo for printing, extracts HP's
official ARM64 `bb_marvell.so` for scanning, and writes the HPLIP plug-in state
file required before HPLIP will load either plug-in. You must accept HP's
plug-in license for the scan component:

```sh
make
sudo ./scripts/install-m1132.sh \
  --version "$(awk -F= '/^\[hplip\]/{h=1;next} /^\[/{h=0} h && /^version=/{print $2}' /etc/hp/hplip.conf)" \
  --hplip-home /usr/share/hplip \
  --accept-hp-license
```

Expected installed paths:

```text
/usr/share/hplip/prnt/plugins/lj.so
/usr/share/hplip/scan/plugins/bb_marvell.so
/var/lib/hp/hplip.state
```

## Create The CUPS Queue

Connect and power on the printer, then run:

```sh
sudo systemctl restart cups
sudo ./scripts/setup-cups-m1132.sh --queue M1132 --default --test-page
```

The script uses `lpinfo -v` to find the HPLIP `hp:/...` device URI and
`lpinfo -m` to find the M1132 model. If discovery fails:

```sh
/usr/lib/cups/backend/hp
hp-probe -busb
hp-makeuri BUS:DEVICE
sudo ./scripts/setup-cups-m1132.sh --device-uri 'hp:/usb/HP_LaserJet_Professional_M1132_MFP?serial=SERIAL'
```

## Verify Printing And Scanning

```sh
lpstat -p M1132 -l
lp -d M1132 /usr/share/cups/data/testprint
scanimage -L
```

For a fuller checklist, see [docs/cups-m1132-runbook.md](docs/cups-m1132-runbook.md).

## Analyze the official plug-in

```sh
./scripts/download-hplip-plugin.sh 3.23.12
./scripts/analyze-official-plugin.sh downloads/hplip-3.23.12-plugin.run
./tests/test_plugin_symbols.sh build/lj.so extracted/official-plugin/bb_marvell-arm64.so
```

The analysis script prints the available architectures and exported symbols.

## Legal note

HP's plug-in license restricts modification, transfer, and disassembly. This
repository uses public HPLIP source interfaces and exported symbol names for
interoperability. Do not commit HP plug-in binaries to this repo.
