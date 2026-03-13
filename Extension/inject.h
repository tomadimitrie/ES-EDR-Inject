#ifndef inject_h
#define inject_h

#include <mach/mach_vm.h>
#import <EndpointSecurity/EndpointSecurity.h>

void inject_library(const es_message_t* message, pid_t pid);

#endif /* inject_h */
