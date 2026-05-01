#include "hplip_lj_plugin.h"

#include <jbig.h>
#include <stddef.h>
#include <string.h>

typedef struct {
    unsigned char *data;
    unsigned long size;
} OutputCursor;

static void write_bie(unsigned char *start, size_t len, void *opaque)
{
    OutputCursor *cursor = (OutputCursor *)opaque;
    if (len == 0) {
        return;
    }

    memcpy(cursor->data + cursor->size, start, len);
    cursor->size += (unsigned long)len;
}

int hp_init_lib(int flag)
{
    (void)flag;
    return 1;
}

int hp_encode_bits_to_jbig(int width, int height, unsigned char **input,
                           HPLJZjcBuff *output, HPLJZjsJbgEncSt *state)
{
    struct jbg_enc_state encoder;
    OutputCursor cursor;
    unsigned char *planes[1];

    if (width <= 0 || height <= 0 || input == NULL || *input == NULL ||
        output == NULL || output->pszCompressedData == NULL || state == NULL) {
        return 0;
    }

    planes[0] = *input;
    cursor.data = output->pszCompressedData;
    cursor.size = 0;

    memset(state, 0, sizeof(*state));
    state->xd = (unsigned long)width;
    state->yd = (unsigned long)height;
    state->l0 = (unsigned long)height;
    state->mx = 16;
    state->my = 0;
    state->order = JBG_ILEAVE | JBG_SMID;
    state->planes = 1;
    state->dl = 0;
    state->d = 0;
    state->options = 0;

    jbg_enc_init(&encoder, (unsigned long)width, (unsigned long)height, 1,
                 planes, write_bie, &cursor);
    jbg_enc_options(&encoder, state->order, state->l0, state->mx, state->my,
                    state->options);
    jbg_enc_out(&encoder);
    jbg_enc_free(&encoder);

    output->dwTotalSize = cursor.size;
    return 1;
}
