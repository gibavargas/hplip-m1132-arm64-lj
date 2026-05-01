#ifndef HPLIP_LJ_PLUGIN_H
#define HPLIP_LJ_PLUGIN_H

#ifdef __cplusplus
extern "C" {
#endif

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

#ifdef __cplusplus
}
#endif

#endif
