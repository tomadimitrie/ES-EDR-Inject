#import "HookingEngine.h"
#import "inject-Swift.h"
#import <mach/mach.h>
#import <mach/mach_vm.h>
#import "asm_helper.h"
#import "asm_defs.h"
#import <cstring>

@implementation HookingEngine
- (instancetype)init {
    self = [super init];
    return self;
}

- (void) hookAll {
    NSArray<Hook *>* hooks = [Globals hookedFunctions];
    [hooks enumerateObjectsUsingBlock:^(Hook * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        [self hookOne:obj withIndex:idx];
    }];
}

- (void) hookOne:(Hook *)hook withIndex:(NSUInteger)index {
    kern_return_t status = KERN_FAILURE;
    mach_vm_address_t functionAddress = (mach_vm_address_t)[hook address];
    printf("Hooking function at %llx\n", functionAddress);
    
    mach_vm_address_t trampoline;
    status = mach_vm_allocate(mach_task_self(), &trampoline, 0x1000, VM_FLAGS_ANYWHERE);
    if (status != KERN_SUCCESS) {
        printf("mach_vm_allocate (trampoline) %d\n", status);
        return;
    }
    
    mach_vm_address_t stolenBytes;
    status = mach_vm_allocate(mach_task_self(), &stolenBytes, 0x1000, VM_FLAGS_ANYWHERE);
    if (status != KERN_SUCCESS) {
        printf("mach_vm_allocate (stolenBytes) %d\n", status);
        return;
    }
    
    ks_err ksStatus;
    Assembled trampolineAssembled = { 0 };
    ksStatus = [[Assembler singleton] assemble:@[
        [[Mov64Instruction alloc] initWithReg:9 arg:index],
        [[Mov64Instruction alloc] initWithReg:10 arg:stolenBytes],
        [[Mov64Instruction alloc] initWithReg:15 arg:(uintptr_t)&asmdispatcher],
        [[IndirectJumpRegInstruction alloc] initWithReg:15],
    ] result:&trampolineAssembled];
    if (ksStatus != KS_ERR_OK) {
        printf("Assembler:assemble(trampoline) %d\n", ksStatus);
        return;
    }
    memcpy((void *) trampoline, trampolineAssembled.encoded, trampolineAssembled.size);
    
    Assembled hookAssembled = { 0 };
    ksStatus = [[Assembler singleton] assemble:@[
        [[Mov64Instruction alloc] initWithReg:9 arg:(uintptr_t)trampoline],
        [[IndirectJumpRegInstruction alloc] initWithReg:9],
    ] result:&hookAssembled];
    if (ksStatus != KS_ERR_OK) {
        printf("Assembler:assemble(trampoline) %d\n", ksStatus);
        return;
    }
    
    printf("Stolen bytes at %llx, size %zu\n", stolenBytes, hookAssembled.size);
    memcpy((void *)stolenBytes, (void *)functionAddress, hookAssembled.size);
    
    Assembled relayAssembled;
    ksStatus = [[Assembler singleton] assemble:@[
        [[Mov64Instruction alloc] initWithReg:9 arg:(uintptr_t)((char *)functionAddress + hookAssembled.size)],
        [[IndirectJumpRegInstruction alloc] initWithReg:9]
    ] result:&relayAssembled];
    if (ksStatus != KS_ERR_OK) {
        printf("Assembler:assemble(relay) %d\n", ksStatus);
        return;
    }
    memcpy((void *)((char *)stolenBytes + hookAssembled.size), relayAssembled.encoded, relayAssembled.size);
    
    status = mach_vm_protect(mach_task_self(), trampoline, 0x1000, FALSE, VM_PROT_READ | VM_PROT_EXECUTE);
    if (status != KERN_SUCCESS) {
        printf("mach_vm_protect (trampoline) %d", status);
        return;
    }
    puts("Protected RX (trampoline)");
    
    status = mach_vm_protect(mach_task_self(), stolenBytes, 0x1000, FALSE, VM_PROT_READ | VM_PROT_EXECUTE);
    if (status != KERN_SUCCESS) {
        printf("mach_vm_protect (stolenBytes) %d", status);
        return;
    }
    puts("Protected RX (stolenBytes)");

    status = mach_vm_protect(mach_task_self(), functionAddress, 0x1000, FALSE, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (status != KERN_SUCCESS) {
        printf("mach_vm_protect %d", status);
        return;
    }
    puts("protected RW");

    memcpy((void *)functionAddress, hookAssembled.encoded, hookAssembled.size);

    status = mach_vm_protect(mach_task_self(), functionAddress, 0x1000, FALSE, VM_PROT_READ | VM_PROT_EXECUTE);
    if (status != KERN_SUCCESS) {
        printf("mach_vm_protect %d", status);
        return;
    }
    puts("protected RX");
}
@end

extern "C"
int cdispatcher(
    void* arg1,
    void* arg2,
    void* arg3,
    void* arg4,
    void* arg5,
    void* arg6,
    void* arg7,
    void* arg8
) {
    int hookIndex;
    void* returnAddress;
    asm volatile(
        "mov %w0, w14"
        : "=r"(hookIndex)
    );
    asm volatile(
        "mov %0, x15"
        : "=r"(returnAddress)
    );
    printf("Hook index: %d, return address: %p\n", hookIndex, returnAddress);
    NSArray<HookCallback *>* callbacks = [[Globals callbacks] objectAtIndex:hookIndex];
    __block int shouldContinue = 1;
    puts("executing pre callbacks");
    [callbacks enumerateObjectsUsingBlock:^(HookCallback * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        printf("calling callback at %p\n", [obj callback]);
        int response = [obj callback](arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, returnAddress);
        printf("callback responded %d\n", response);
        if (response == 0) {
            shouldContinue = 0;
            *stop = YES;
        }
    }];
    printf("final response %d\n", shouldContinue);
    return shouldContinue;
}

void killproc() {
    abort();
}
