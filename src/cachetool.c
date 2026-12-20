// cachetool: work with Dota 2's MoltenVK pipeline cache blobs in a process that is NOT the game.
// It loads the game's own libMoltenVK.dylib, so the data format and cache identity are the game's.
//
//   cachetool info  <blob>                     print the cache header
//   cachetool check <blob>                     exit 0 if the blob's header matches this Mac's
//                                              GPU and MoltenVK (what the game checks), 1 if not
//   cachetool merge <out.blob> <in.blob>...    maintainers only (the app does not use it): load every
//                                              input into a VkPipelineCache, merge them
//                                              (vkMergePipelineCaches) and write the result
//   cachetool checked-merge <out> <base> <saved>   post-game merge with exact input size checks
//   cachetool prime <blob>                     load the blob and write nothing: every MSL entry is
//                                              compiled into Apple's library cache. Run from a path
//                                              as long as the game's (the app's rebuild does that),
//                                              the entries are the ones the game reads at its start
//                                              (docs/FINDINGS.md, 2026-11-24).
//
// Loading a blob makes MoltenVK compile every cached MSL source into a Metal library, so `merge`
// also exercises Apple's Metal compiler for all entries (see docs/shader-cache.md).
//
// Exit codes: 0 success (for `check`: match), 1 `check` only: MISMATCH, 2 usage, 3 error (a file
// that cannot be read or written, a Vulkan call that failed).
// Build: make -C src   (x86_64, like the game). Run with DYLD_LIBRARY_PATH=<game>/bin/osx64.
#include "radeon.h"
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <vulkan/vulkan.h>

// what = the call that failed, code = its VkResult (0: none, for example "out of memory")
static void die(const char* what, int code) {
    if (code) fprintf(stderr, "cachetool: %s (VkResult %d)\n", what, code);
    else fprintf(stderr, "cachetool: %s\n", what);
    exit(3); // not 1: for `check`, 1 means MISMATCH
}

// a file or system call that failed: the file and the reason
static void dieFile(const char* path, const char* reason) {
    fprintf(stderr, "cachetool: %s: %s\n", path, reason);
    exit(3);
}

static void* readFile(const char* path, size_t* size) {
    FILE* f = fopen(path, "rb");
    if (!f) dieFile(path, strerror(errno));
    if (fseek(f, 0, SEEK_END)) dieFile(path, strerror(errno));
    long end = ftell(f);
    if (end < 0 || fseek(f, 0, SEEK_SET)) dieFile(path, strerror(errno));
    *size = (size_t)end;
    void* data = malloc(*size ? *size : 1);
    if (!data) dieFile(path, "out of memory");
    if (fread(data, 1, *size, f) != *size) dieFile(path, ferror(f) ? strerror(errno) : "short read");
    fclose(f);
    return data;
}

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec / 1e9;
}

static void printHeader(const char* label, const unsigned char* d, size_t size) {
    if (size < 32) { printf("%s: %zu bytes, too small for a cache header\n", label, size); return; }
    uint32_t h[4];
    memcpy(h, d, 16);
    printf("%s: %zu bytes, header_len=%u version=%u vendor=%#x device=%#x uuid=", label, size, h[0], h[1], h[2], h[3]);
    for (int i = 0; i < 16; i++) printf("%02X", d[16 + i]);
    printf("\n");
}

int main(int argc, char** argv) {
    if (argc == 3 && !strcmp(argv[1], "info")) {
        size_t size;
        unsigned char* data = readFile(argv[2], &size);
        printHeader(argv[2], data, size);
        return 0;
    }
    int probe = argc == 2 && !strcmp(argv[1], "device");
    int check = argc == 3 && !strcmp(argv[1], "check");
    int prime = argc == 3 && !strcmp(argv[1], "prime");
    int checked = argc == 5 && !strcmp(argv[1], "checked-merge");
    if (!probe && !check && !prime && !checked && (argc < 4 || strcmp(argv[1], "merge"))) {
        fprintf(stderr, "usage: cachetool device | info <blob> | check <blob> | prime <blob> | merge <out.blob> <in.blob>... | checked-merge <out> <base> <saved>\n");
        return 2;
    }

    VkApplicationInfo app = { .sType = VK_STRUCTURE_TYPE_APPLICATION_INFO, .apiVersion = VK_API_VERSION_1_1 };
    VkInstanceCreateInfo ici = { .sType = VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO, .pApplicationInfo = &app };
    VkInstance instance;
    VkResult r = vkCreateInstance(&ici, NULL, &instance);
    if (r) die("vkCreateInstance", r);
    uint32_t count = 0;
    r = vkEnumeratePhysicalDevices(instance, &count, NULL);
    if (r != VK_SUCCESS || !count) die("no Vulkan devices", r);
    VkPhysicalDevice *devices = calloc(count, sizeof *devices);
    if (!devices) die("out of memory", 0);
    r = vkEnumeratePhysicalDevices(instance, &count, devices);
    if (r != VK_SUCCESS) die("incomplete device enumeration", r);
    uint32_t chosen = UINT32_MAX;
    VkPhysicalDeviceProperties props;
    for (uint32_t i = 0; i < count; ++i) {
        vkGetPhysicalDeviceProperties(devices[i], &props);
        if (probe) printf("GPU[%u] %s vendor=%#x device=%#x\n", i, props.deviceName, props.vendorID, props.deviceID);
        if (!targetGPU(props.vendorID, props.deviceID)) continue;
        if (chosen != UINT32_MAX) die("multiple GPUs match 1002:7340", 0);
        chosen = i;
    }
    if (chosen == UINT32_MAX) die("AMD Radeon Pro 5500M (1002:7340) unavailable", 0);
    VkPhysicalDevice gpu = devices[chosen];
    free(devices);
    vkGetPhysicalDeviceProperties(gpu, &props);
    printf("device-index=%u\n", chosen);
    printf("device: %s vendor=%#x device=%#x uuid=", props.deviceName, props.vendorID, props.deviceID);
    for (int i = 0; i < 16; i++) printf("%02X", props.pipelineCacheUUID[i]);
    printf("\n");
    if (probe) return 0;
    if (check) { // same fields the game compares before it uses a blob
        size_t size;
        unsigned char* data = readFile(argv[2], &size);
        int ok = matchingBlob(data, size, props.vendorID, props.deviceID, props.pipelineCacheUUID);
        printHeader(argv[2], data, size);
        printf("%s\n", ok ? "match" : "MISMATCH");
        return ok ? 0 : 1;
    }
    float priority = 1;
    VkDeviceQueueCreateInfo qci = { .sType = VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO, .queueCount = 1, .pQueuePriorities = &priority };
    VkDeviceCreateInfo dci = { .sType = VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO, .queueCreateInfoCount = 1, .pQueueCreateInfos = &qci };
    VkDevice device;
    r = vkCreateDevice(gpu, &dci, NULL, &device);
    if (r) die("vkCreateDevice", r);

    int first = prime ? 2 : 3, inputs = argc - first;
    size_t baseBytes = 0, totalBytes = 0;
    VkPipelineCache* caches = calloc((size_t)inputs, sizeof *caches);
    if (!caches) die("out of memory", 0);
    for (int i = 0; i < inputs; i++) {
        size_t size;
        unsigned char* data = readFile(argv[first + i], &size);
        printHeader(argv[first + i], data, size);
        if (!matchingBlob(data, size, props.vendorID, props.deviceID, props.pipelineCacheUUID))
            die("cache header does not match the selected Radeon and MoltenVK", 0);
        // MoltenVK 1.2.5's archive ends in a zero entry tag. A valid header alone
        // doesn't prevent a torn write from producing a partially loaded cache.
        if (checked && (size < 36 || memcmp(data + size - 4, "\0\0\0\0", 4)))
            die("incomplete MoltenVK archive", 0);
        if (i == 0) baseBytes = size;
        totalBytes += size;
        VkPipelineCacheCreateInfo pci = { .sType = VK_STRUCTURE_TYPE_PIPELINE_CACHE_CREATE_INFO, .initialDataSize = size, .pInitialData = data };
        double start = now();
        r = vkCreatePipelineCache(device, &pci, NULL, &caches[i]);
        if (r) die("vkCreatePipelineCache", r);
        size_t loaded = 0;
        r = vkGetPipelineCacheData(device, caches[i], &loaded, NULL);
        if (r) die("vkGetPipelineCacheData input", r);
        if (checked && loaded != size) die("cache did not fully reload", 0);
        printf("  loaded in %.2f s, re-serializes to %zu bytes\n", now() - start, loaded);
        free(data);
    }
    if (prime) return 0;
    if (inputs > 1) {
        r = vkMergePipelineCaches(device, caches[0], (uint32_t)inputs - 1, caches + 1);
        if (r) die("vkMergePipelineCaches", r);
    }
    size_t size = 0;
    r = vkGetPipelineCacheData(device, caches[0], &size, NULL);
    if (r) die("vkGetPipelineCacheData size", r);
    if (checked && (size < baseBytes || size > totalBytes)) die("unexpected merge size", 0);
    size_t expected = size;
    void* out = malloc(size);
    if (!out) die("out of memory", 0);
    r = vkGetPipelineCacheData(device, caches[0], &size, out);
    if (r) die("vkGetPipelineCacheData", r);
    if (checked && size != expected) die("short merge output", 0);
    FILE* f = fopen(argv[2], "wb");
    if (!f || fwrite(out, 1, size, f) != size || fclose(f)) dieFile(argv[2], strerror(errno));
    printHeader(argv[2], out, size);
    return 0;
}
