/* Preloaded into the window manager when a computer has a screen driver but no working 3D (VirtualBox, some new graphics cards).
 * Without this, wlroots insists on the device's 3D side, which fails. Hiding that side makes it draw on the screen device itself,
 * with the processor doing the work. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdlib.h>
#include <string.h>

typedef const char *(*query_fn)(void *, int);

__attribute__((constructor)) static void init(void) { unsetenv("LD_PRELOAD"); } /* only for this program, not the apps it starts */

char *drmGetRenderDeviceNameFromFd(int fd) { (void)fd; return NULL; }

const char *eglQueryString(void *dpy, int name)
{
    static query_fn real;
    static char *list;
    if (!real) real = (query_fn)dlsym(RTLD_NEXT, "eglQueryString");
    const char *s = real ? real(dpy, name) : NULL;
    if (!s || dpy || name != 0x3055 /* EGL_EXTENSIONS */) return s;
    if (!list && (list = strdup(s))) {
        char *p = strstr(list, "EGL_EXT_platform_device");
        if (p) memset(p, ' ', strlen("EGL_EXT_platform_device"));
    }
    return list ? list : s;
}
