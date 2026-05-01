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

The HPLIP print paths for `LJZjsMono` call `LoadPlugin("lj.so")`, then resolve:

- `hp_init_lib`
- `hp_encode_bits_to_jbig`

The plug-in archive also contains `lj-arm64.so`, so modern official plug-ins
already include an aarch64 binary. This repository is useful when a distro,
packaging flow, or policy needs a locally built open replacement instead of the
HP binary blob.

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
