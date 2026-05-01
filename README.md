# hplip-m1132-arm64-lj

Open replacement for the HPLIP `lj.so` print plug-in interface used by the
HP LaserJet Professional M1132 MFP (`LJZjsMono`). It builds on aarch64 Linux
and exports the symbols HPLIP resolves at runtime.

This repo is MIT licensed. It does not redistribute HP's proprietary HPLIP
plug-in or firmware files.

## What was found

The official `hplip-3.23.12-plugin.run` archive already includes
`lj-arm64.so`. For systems where using HP's binary plug-in is acceptable, the
shortest route is to install the official plug-in that matches the installed
HPLIP version.

For systems that need a locally built open component, this project provides a
small `lj.so` replacement that uses the system JBIG library.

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

## Analyze the official plug-in

```sh
./scripts/download-hplip-plugin.sh 3.23.12
./scripts/analyze-official-plugin.sh downloads/hplip-3.23.12-plugin.run
```

The analysis script prints the available architectures and exported symbols.

## Legal note

HP's plug-in license restricts modification and disassembly. This repository
uses public HPLIP source interfaces and exported symbol names for
interoperability. Do not commit HP plug-in binaries to this repo.
