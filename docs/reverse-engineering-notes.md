# HPLIP M1132 Plugin Notes

This project does not ship HP's proprietary plug-in and does not modify it.
The official plug-in license says the plug-in may not be disassembled unless
HP consents or a local legal exception applies. The work here uses the public
HPLIP source interfaces and exported ELF symbol names to make a replacement
`lj.so` for interoperability.

## Device path

HPLIP 3.23.12 identifies the HP LaserJet Professional M1132 MFP as:

- model section: `hp_laserjet_professional_m1132_mfp`
- tech class: `LJZjsMono`
- family class: `LJ-Class4`
- USB VID/PID: `03f0:042a`
- firmware download: `False`
- scan type: `8` / `HPMUD_SCANTYPE_MARVELL2`

The HPLIP print paths for `LJZjsMono` call `LoadPlugin("lj.so")`, then resolve:

- `hp_init_lib`
- `hp_encode_bits_to_jbig`

The plug-in archive also contains `lj-arm64.so`, so modern official plug-ins
already include an aarch64 binary. This repository is useful when a distro,
packaging flow, or policy needs a locally built open replacement instead of the
HP print binary blob.

## Scan Path

The M1132 scan path uses HPLIP's SANE backend `hpaio`, which dispatches
`scan-type=8` to `scan/sane/marvell.c`. That backend opens the
`HP-MARVELL-SCAN` hpmud channel and loads:

```text
scan/plugins/bb_marvell.so
```

The expected exported functions are:

```text
bb_open
bb_close
bb_get_parameters
bb_is_paper_in_adf
bb_start_scan
bb_get_image_data
bb_end_page
bb_end_scan
```

Those functions implement device I/O over `hpmud_read_channel` and
`hpmud_write_channel`. The official plug-in archive contains
`bb_marvell-arm64.so`; this repository's install script extracts it locally
after explicit HP license acceptance instead of redistributing it.

## HPLIP Plug-in State

HPLIP does not only check for files on disk. `common/utils.c` calls
`validate_plugin_version()` before loading print, scan, or fax plug-in
libraries. That function compares `/etc/hp/hplip.conf` `[hplip] version` with
`/var/lib/hp/hplip.state` `[plugin] version`.

The install flow therefore writes:

```ini
[plugin]
installed=1
eula=1
version=<installed HPLIP version>
```

Without this state file, CUPS/SANE can fail as if the plug-in were missing even
when `lj.so` and `bb_marvell.so` are installed in the right directories.

## Exported ABI

The public ABI expected by HPLIP is:

```c
typedef struct {
    unsigned char *pszCompressedData;
    unsigned long dwTotalSize;
} HPLJZjcBuff;

typedef struct {
    unsigned long xd;
    unsigned long yd;
    unsigned long l0;
    unsigned int mx;
    unsigned int my;
    int order;
    int planes;
    int dl;
    int d;
    int options;
} HPLJZjsJbgEncSt;

int hp_init_lib(int flag);
int hp_encode_bits_to_jbig(int width, int height, unsigned char **input,
                           HPLJZjcBuff *output, HPLJZjsJbgEncSt *state);
```

`hpcups` appends the `HPLJZjsJbgEncSt` struct after the compressed JBIG bytes,
so the replacement fills the struct with the same dimensions and encoder
parameters it used.
