#import <Foundation/Foundation.h>
#include "utils.h"
#include <Kernel/sys/imgact.h>
#include <os/log.h>

void cmdLineFromEsEvent(
    const es_message_t* _Nonnull event,
    int* _Nonnull argc,
    char* _Nonnull * _Nullable argvStart,
    char* _Nonnull * _Nullable argvEnd
) {
//    unsigned int csFlags = event->process->codesigning_flags;
//    struct image_params* image = (struct image_params* )((char *) csFlags - __offsetof(struct image_params, ip_csflags));
//    os_log(OS_LOG_DEFAULT, "%p", image);
//    *argc = image->ip_argc;
//    *argvStart = image->ip_startargv;
//    *argvEnd = image->ip_endargv;
}
