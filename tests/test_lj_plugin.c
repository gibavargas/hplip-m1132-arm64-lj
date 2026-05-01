#include "../src/hplip_lj_plugin.h"

#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef int (*init_fn)(int);
typedef int (*encode_fn)(int, int, unsigned char **, HPLJZjcBuff *,
                         HPLJZjsJbgEncSt *);

int main(int argc, char **argv)
{
    void *handle;
    init_fn init;
    encode_fn encode;
    unsigned char input[16];
    unsigned char output_data[4096];
    unsigned char *input_ptr = input;
    HPLJZjcBuff output;
    HPLJZjsJbgEncSt state;

    if (argc != 2) {
        fprintf(stderr, "usage: %s /path/to/lj.so\n", argv[0]);
        return 2;
    }

    handle = dlopen(argv[1], RTLD_NOW);
    if (handle == NULL) {
        fprintf(stderr, "dlopen failed: %s\n", dlerror());
        return 1;
    }

    init = (init_fn)dlsym(handle, "hp_init_lib");
    encode = (encode_fn)dlsym(handle, "hp_encode_bits_to_jbig");
    if (init == NULL || encode == NULL) {
        fprintf(stderr, "required symbols missing\n");
        return 1;
    }

    memset(input, 0xaa, sizeof(input));
    memset(output_data, 0, sizeof(output_data));
    memset(&state, 0, sizeof(state));
    output.pszCompressedData = output_data;
    output.dwTotalSize = 0;

    if (!init(1)) {
        fprintf(stderr, "hp_init_lib returned failure\n");
        return 1;
    }

    if (!encode(16, 8, &input_ptr, &output, &state)) {
        fprintf(stderr, "hp_encode_bits_to_jbig returned failure\n");
        return 1;
    }

    if (output.dwTotalSize == 0 || state.xd != 16 || state.yd != 8 ||
        state.planes != 1) {
        fprintf(stderr, "unexpected encoder output\n");
        return 1;
    }

    dlclose(handle);
    return 0;
}
