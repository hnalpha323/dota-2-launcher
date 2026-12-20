#pragma once
#include <stdint.h>
#include <string.h>

// The target Mac reports PCI 1002:7340. Require both IDs even if only one GPU is visible.
static inline int targetGPU(uint32_t vendor, uint32_t device) {
    return vendor == 0x1002 && device == 0x7340;
}

static inline int matchingBlob(const void *data, size_t size, uint32_t vendor, uint32_t device,
                               const uint8_t uuid[16]) {
    if (size < 32) return 0;
    uint32_t h[4];
    memcpy(h, data, sizeof h);
    return h[0] == 32 && h[1] == 1 && h[2] == vendor && h[3] == device &&
           !memcmp((const uint8_t *)data + 16, uuid, 16);
}
