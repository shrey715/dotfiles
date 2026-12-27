// Lets Discord look up servers by IPv4 first, and by IPv6 only when there is nothing else.
// Ubuntu's kernel 7.3.0-23 stops apps in a Flatpak while the C library sorts both kinds, and it aborts them:
// https://bugs.launchpad.net/ubuntu/+source/linux/+bug/2193725. Can go once a fixed kernel runs.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <netdb.h>
#include <sys/socket.h>

int getaddrinfo(const char *name, const char *service, const struct addrinfo *hints, struct addrinfo **found) {
    static __typeof__(getaddrinfo) *real;
    if (!real && !(real = (__typeof__(getaddrinfo) *)dlsym(RTLD_NEXT, "getaddrinfo"))) return EAI_SYSTEM;
    if (name && (!hints || hints->ai_family == AF_UNSPEC)) {
        struct addrinfo only = hints ? *hints : (struct addrinfo){.ai_flags = AI_V4MAPPED | AI_ADDRCONFIG};
        only.ai_family = AF_INET;
        if (real(name, service, &only, found) == 0) return 0;
    }
    return real(name, service, hints, found);
}
