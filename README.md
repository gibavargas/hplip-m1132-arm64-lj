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
sudo apt-get install build-essential libjbig-dev pkg-config
make
make test
sudo make install PREFIX=/usr
```

HPLIP normally looks for print plug-ins below:

```text
/usr/share/hplip/prnt/plugins/lj.so
```

Confirm your local path in `/etc/hp/hplip.conf` under `[dirs] home`.

## Install Printing And Scanning For M1132

This installs the MIT `lj.so` built by this repo for printing and extracts
HP's official ARM64 `bb_marvell.so` for scanning. You must accept HP's plug-in
license for the scan component:

```sh
make
sudo ./scripts/install-m1132.sh \
  --version 3.23.12 \
  --hplip-home /usr/share/hplip \
  --accept-hp-license
```

After installing, restart CUPS and test:

```sh
sudo systemctl restart cups
lpinfo -m | grep -i m1132
scanimage -L
```

Expected installed paths:

```text
/usr/share/hplip/prnt/plugins/lj.so
/usr/share/hplip/scan/plugins/bb_marvell.so
```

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
