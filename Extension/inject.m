#include "inject.h"
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#include <mach/mach.h>
#include <sys/sysctl.h>
#include <os/log.h>
#include <dlfcn.h>
#include <keystone/keystone.h>
#include "asm_helper.h"


kern_return_t inject_allocate(mach_port_name_t port, mach_vm_address_t* address, size_t size) {
    kern_return_t status = KERN_FAILURE;
    
    status = mach_vm_allocate(port, address, size, VM_FLAGS_ANYWHERE);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_allocate %d", status);
        return status;
    }
    os_log(OS_LOG_DEFAULT, "allocated at address %llx", *address);
    return KERN_SUCCESS;
}

kern_return_t inject_write(
    mach_port_name_t port,
    mach_vm_address_t dst,
    unsigned char* src,
    size_t offset,
    size_t size,
    vm_prot_t prot
) {
    kern_return_t status = KERN_FAILURE;
    
    status = mach_vm_protect(port, dst, size, FALSE, VM_PROT_READ | VM_PROT_WRITE);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "code mach_vm_protect %d", status);
        return status;
    }
    os_log(OS_LOG_DEFAULT, "protected RW");
    
    status = mach_vm_write(port, dst + offset, (vm_address_t)src, (mach_msg_type_number_t)size);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_write %d", status);
        return status;
    }
    os_log(OS_LOG_DEFAULT, "written %zu at %llx + %zu", size, dst, offset);
    
    status = mach_vm_protect(port, dst, size, FALSE, VM_PROT_READ | prot);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "code mach_vm_protect %d", status);
        return status;
    }
    os_log(OS_LOG_DEFAULT, "protected");

    return KERN_SUCCESS;
}

kern_return_t get_base(mach_port_name_t port, vm_map_offset_t* offset) {
    kern_return_t status = KERN_FAILURE;
    vm_map_offset_t vmoffset;
    vm_map_size_t vmsize;
    uint32_t nesting_depth = 0;
    struct vm_region_submap_info_64 vbr;
    mach_msg_type_number_t vbrcount = 16;

    *offset = 0;
    
    status = mach_vm_region_recurse(
        port,
        &vmoffset,
        &vmsize,
        &nesting_depth,
        (vm_region_recurse_info_t)&vbr,
        &vbrcount
    );
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_region_recurse %d", status);
        return status;
    }
    os_log(OS_LOG_DEFAULT, "offset = %llx", vmoffset);
    
    *offset = vmoffset;
    return KERN_SUCCESS;
}

kern_return_t parse_mach(mach_port_name_t port, vm_map_offset_t base, uint64_t* entrypointOffset, vm_map_offset_t* entrypointAddress) {
    kern_return_t status = KERN_FAILURE;
    vm_map_offset_t current = base;
    vm_offset_t read;
    mach_msg_type_number_t readCount;
    
    *entrypointOffset = 0;
    
    status = mach_vm_read(port, current, sizeof(struct mach_header_64), &read, &readCount);
    if (status != KERN_SUCCESS){
        os_log(OS_LOG_DEFAULT, "mach_vm_read %d", status);
        return status;
    }
    struct mach_header_64* header = (struct mach_header_64 *)read;
    os_log(OS_LOG_DEFAULT, "magic: %x", header->magic);
    unsigned nCmds = header->ncmds;
    os_log(OS_LOG_DEFAULT, "%u commands found", nCmds);
    
    current += sizeof(struct mach_header_64);
    
    for (int i = 0; i < nCmds; i += 1) {
        status = mach_vm_read(port, current, sizeof(struct load_command), &read, &readCount);
        if (status != KERN_SUCCESS) {
            os_log(OS_LOG_DEFAULT, "mach_vm_read %d", status);
            return status;
        }
        struct load_command* commandHeader = (struct load_command *)read;
        uint32_t commandSize = commandHeader->cmdsize;
        uint32_t commandType = commandHeader->cmd;
        
//        os_log(OS_LOG_DEFAULT, "found command with type %u and size %u", commandType, commandSize);
        
        void* mem = malloc(commandSize);
        memcpy(mem, &commandHeader, sizeof(struct load_command));

        current += sizeof(struct load_command);
        
        status = mach_vm_read(port, current, commandSize, &read, &readCount);
        if (status != KERN_SUCCESS) {
            os_log(OS_LOG_DEFAULT, "mach_vm_read %d", status);
            return status;
        }
        
        memcpy(mem + sizeof(struct load_command), (const void *)read, commandSize - sizeof(struct load_command));
        
        if (commandType == LC_MAIN) {
            os_log(OS_LOG_DEFAULT, "found main command");
            struct entry_point_command entrypoint = *(struct entry_point_command *)mem;
            os_log(OS_LOG_DEFAULT, "entrypoint: %llx", entrypoint.entryoff);
            *entrypointOffset = entrypoint.entryoff;
            *entrypointAddress = current - sizeof(struct load_command) + offsetof(struct entry_point_command, entryoff);
        }
        free(mem);
        
        current += commandSize - sizeof(struct load_command);
    }
    return KERN_SUCCESS;
}

kern_return_t patch_entrypoint(mach_port_name_t port, uint64_t address) {
    kern_return_t status = KERN_FAILURE;
    
    status = mach_vm_protect(port, address, 0x1000, false, VM_PROT_READ | VM_PROT_WRITE);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "RW mach_vm_protect %d", status);
        return status;
    }
    
    char patch[] = "\x00\x00\x20\xd4\x00\x00\x20\xd4";
    status = mach_vm_write(port, address, (vm_offset_t)patch, sizeof(patch));
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_write %d", status);
        return status;
    }
    
    status = mach_vm_protect(port, address, 0x1000, false, VM_PROT_READ | VM_PROT_EXECUTE | VM_PROT_COPY);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "RX mach_vm_protect %d", status);
        return status;
    }
    
    return KERN_SUCCESS;
}

void inject_library(const es_message_t* message, pid_t pid) {
    kern_return_t status = KERN_FAILURE;
    
    mach_port_name_t port = MACH_PORT_NULL;
    status = task_for_pid(mach_task_self(), pid, &port);
    if (status != KERN_SUCCESS || !MACH_PORT_VALID(port)) {
        os_log(OS_LOG_DEFAULT, "task_for_pid %d", status);
        return;
    }
    os_log(OS_LOG_DEFAULT, "got task port %x for pid %d", port, pid);
    
    vm_map_offset_t base = 0;
    uint64_t entrypointOffset = 0;
    vm_map_offset_t entrypointAddress = 0;
    
    if (get_base(port, &base) != KERN_SUCCESS) {
        return;
    }
    
    if (parse_mach(port, base, &entrypointOffset, &entrypointAddress) != KERN_SUCCESS) {
        return;
    }
    
    uint64_t entrypoint = base + entrypointOffset;
    os_log(OS_LOG_DEFAULT, "actual entrypoint: %llx at %llx", entrypoint, entrypointAddress);
    
    mach_vm_address_t code = 0;
    if (inject_allocate(port, &code, 0x1000) != KERN_SUCCESS) {
        return;
    }
    
    mach_vm_address_t data = 0;
    if (inject_allocate(port, &data, 0x1000) != KERN_SUCCESS) {
        return;
    }
    
    char dylibName[] = "/Applications/Integrator.app/Contents/Resources/libinject.dylib";
    if (inject_write(port, data, (unsigned char *)dylibName, 0, sizeof(dylibName), 0) != KERN_SUCCESS) {
        return;
    }
    
    ks_err ksStatus;
    Assembled injectAssembled = { 0 };
    ksStatus = [[Assembler singleton] assemble:@[
        [[Mov64Instruction alloc] initWithReg:0 arg:data],
        [[Mov64Instruction alloc] initWithReg:1 arg:RTLD_LAZY],
        [[Mov64Instruction alloc] initWithReg:2 arg:(uint64_t)&dlopen],
        [[CallRegInstruction alloc] initWithReg:2],
        [[Mov64Instruction alloc] initWithReg:5 arg:entrypoint],
        [[IndirectJumpRegInstruction alloc] initWithReg:5],
    ] result:&injectAssembled];
    if (ksStatus != KS_ERR_OK) {
        os_log(OS_LOG_DEFAULT, "Assembler:assemble %d", ksStatus);
        return;
    }
    os_log(OS_LOG_DEFAULT, "assembled injection code");

    if (inject_write(port, code, injectAssembled.encoded, 0, injectAssembled.size, VM_PROT_EXECUTE) != KERN_SUCCESS) {
        return;
    }
    
    ks_free(injectAssembled.encoded);

    uint64_t temp = code - base;
    status = mach_vm_protect(port, entrypointAddress, 0x1000, false, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_protect %d", status);
        return;
    }
    status = mach_vm_write(port, entrypointAddress, (vm_offset_t)&temp, sizeof(temp));
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_write %d", status);
        return;
    }
    status = mach_vm_protect(port, entrypointAddress, 0x1000, false, VM_PROT_READ | VM_PROT_EXECUTE);
    if (status != KERN_SUCCESS) {
        os_log(OS_LOG_DEFAULT, "mach_vm_protect %d", status);
        return;
    }
}
