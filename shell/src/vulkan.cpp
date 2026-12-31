// nexos probe-vk: which graphics cards can Vulkan use here? Loaded by hand, so that nothing else needs the library.
#include "vulkan.h"
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <dlfcn.h>
#include <vector>
int probeVk()
{
    struct App { int32_t type = 0; const void *next = nullptr; const char *name = "nexos"; uint32_t v = 1; const char *engine = "nexos"; uint32_t ev = 1, api = (1u << 22) | (3u << 12); } app;
    struct Make { int32_t type = 1; const void *next = nullptr; uint32_t flags = 0; const App *app = nullptr; uint32_t nl = 0; const char *const *l = nullptr; uint32_t ne = 0; const char *const *e = nullptr; } make; make.app = &app;
    QJsonArray out; void *lib = dlopen("libvulkan.so.1", RTLD_NOW | RTLD_LOCAL); void *in = nullptr;
    if (lib) {
        auto create = reinterpret_cast<int (*)(const Make *, const void *, void **)>(dlsym(lib, "vkCreateInstance")); auto list = reinterpret_cast<int (*)(void *, uint32_t *, void **)>(dlsym(lib, "vkEnumeratePhysicalDevices")); auto props = reinterpret_cast<void (*)(void *, void *)>(dlsym(lib, "vkGetPhysicalDeviceProperties"));
        uint32_t n = 0;
        if (create && list && props && create(&make, nullptr, &in) == 0 && in && list(in, &n, nullptr) == 0 && n) {
            std::vector<void *> d(n); if (list(in, &n, d.data()) >= 0) for (uint32_t i = 0; i < n; i++) {
                alignas(16) uint32_t p[2048] = {}; props(d[i], p); static const char *kinds[] = {"other", "integrated", "discrete", "virtual", "processor"};
                char nm[257] = {}; memcpy(nm, p + 5, 256); out.append(QJsonObject{{"name", QString::fromUtf8(nm)}, {"kind", kinds[p[4] < 5 ? p[4] : 0]}, {"api", QString("%1.%2").arg((p[0] >> 22) & 0x7f).arg((p[0] >> 12) & 0x3ff)}, {"vendor", int(p[2])}, {"device", int(p[3])}, {"ok", p[4] >= 1 && p[4] <= 2 && ((p[0] >> 22) & 0x7f) * 1000 + ((p[0] >> 12) & 0x3ff) >= 1003}}); } } }
    puts(QJsonDocument(out).toJson(QJsonDocument::Compact).constData()); return 0;
}
