#include "callbacks.h"
#import <Foundation/Foundation.h>
#include <dlfcn.h>
#import "inject-Swift.h"

int returnAddressCheck(void* arg1, void* arg2, void* arg3, void* arg4, void* arg5, void* arg6, void* arg7, void* arg8, void* returnAddress) {
    bool shouldContinue = YES;
    
    printf("Return address is 0x%lx", (uintptr_t)returnAddress);
    
    Dl_info info;
    
    if (dladdr(returnAddress, &info) == 0) {
        puts("Return address is not located in a safe region");
        shouldContinue = NO;
        goto exit;
    }
    
    puts("Everything is ok");

exit:
    if (!shouldContinue) {
        puts("Sending exploit notification...");
        [[Globals client] sendExploitNotificationWithTechnique:@"Shellcode:NonText:Suspicious"];
    }
    return shouldContinue;
}
