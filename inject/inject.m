#import "inject.h"
#import <Foundation/Foundation.h>
#import "inject-Swift.h"
#import "HookingEngine.h"
#import <dlfcn.h>
#import "callbacks.h"

@implementation inject

@end

__attribute__((constructor))
static void init(void) {
    puts("Dylib loaded");
    Globals.client = [[XPCClient alloc] init];
    [Globals.client setup];
    void* handle = dlopen("/usr/lib/system/libsystem_c.dylib", RTLD_NOW);
    if (handle == NULL) {
        printf("dlopen: %s", dlerror());
        return;
    }
    void* sym = dlsym(handle, "execl");
    if (sym == NULL) {
        printf("dlsym %s", dlerror());
        return;
    }
    Globals.hookedFunctions = @[
        [[Hook alloc] initWithId:@"execl" address:sym argCount:1]
    ];
    Globals.callbacks = @[
        @[
            [[HookCallback alloc] initWithCallback:returnAddressCheck]
        ]
    ];
    HookingEngine* engine = [[HookingEngine alloc] init];
    [engine hookAll];
}
