#include "../radeon.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    assert(targetGPU(0x1002, 0x7340));
    assert(!targetGPU(0x8086, 0x3e9b));
    assert(!targetGPU(0x1002, 0x73bf));
    uint32_t blob[8] = {32, 1, 0x1002, 0x7340};
    uint8_t uuid[16] = {0};
    assert(matchingBlob(blob, sizeof blob, 0x1002, 0x7340, uuid));
    assert(!matchingBlob(blob, 31, 0x1002, 0x7340, uuid));
    assert(!matchingBlob(blob, sizeof blob, 0x8086, 0x7340, uuid));
    assert(!matchingBlob(blob, sizeof blob, 0x1002, 0x3e9b, uuid));
    uuid[15] = 1;
    assert(!matchingBlob(blob, sizeof blob, 0x1002, 0x7340, uuid));
    puts("Radeon and pipeline cache identity tests passed");
}
