#include "asm_helper.h"
#include <keystone/keystone.h>
#include <os/log.h>

@implementation Instruction
- (NSString* _Nonnull) toString {
    return @"";
}
@end

@implementation Movz16Instruction
- (instancetype _Nonnull) initWithReg:(short)reg arg:(unsigned short)arg {
    self = [super init];
    if (self) {
        [self setReg:reg];
        [self setArg:arg];
    }
    return self;
}

- (NSString* _Nonnull) toString {
    return [NSString stringWithFormat:@"movz x%d, #0x%x", [self reg], [self arg]];
}
@end

@implementation Movk16Instruction
- (instancetype _Nonnull) initWithReg:(short)reg arg:(unsigned short)arg offset:(int)offset {
    self = [super init];
    if (self) {
        [self setReg:reg];
        [self setArg:arg];
        [self setOffset:offset];
    }
    return self;
}

- (NSString* _Nonnull) toString {
    return [NSString stringWithFormat:@"movk x%d, #0x%x, lsl %d", [self reg], [self arg], [self offset]];
}
@end

@implementation Mov64Instruction
- (instancetype _Nonnull) initWithReg:(short)reg arg:(unsigned long long)arg {
    self = [super init];
    if (self) {
        [self setReg:reg];
        [self setArg:arg];
    }
    return self;
}

- (NSString* _Nonnull) toString {
    NSArray<NSString *>* components = @[
        [[[Movz16Instruction alloc] initWithReg:[self reg] arg:[self arg] & 0xffff] toString],
        [[[Movk16Instruction alloc] initWithReg:[self reg] arg:([self arg] >> 16) & 0xffff offset:16] toString],
        [[[Movk16Instruction alloc] initWithReg:[self reg] arg:([self arg] >> 32) & 0xffff offset:32] toString],
        [[[Movk16Instruction alloc] initWithReg:[self reg] arg:([self arg] >> 48) & 0xffff offset:48] toString],
    ];
    return [components componentsJoinedByString:@"\n"];
}
@end

@implementation CallRegInstruction
- (instancetype _Nonnull) initWithReg:(short)reg {
    self = [super init];
    if (self) {
        [self setReg:reg];
    }
    return self;
}

- (NSString* _Nonnull) toString {
    return [NSString stringWithFormat:@"blr x%d", [self reg]];
}
@end

@implementation RetInstruction
- (NSString* _Nonnull) toString {
    return @"ret";
}
@end

@implementation IndirectJumpRegInstruction
- (instancetype _Nonnull) initWithReg:(short)reg {
    self = [super init];
    if (self) {
        [self setReg:reg];
    }
    return self;
}

- (NSString* _Nonnull) toString {
    return [NSString stringWithFormat:@"br x%d", [self reg]];
}
@end

@implementation BrkInstruction
- (NSString* _Nonnull) toString {
    return @"brk #0";
}
@end

@implementation PushRegInstruction
- (instancetype _Nonnull) initWithReg:(short)reg {
    self = [super init];
    if (self) {
        [self setReg:reg];
    }
    return self;
}

- (NSString* _Nonnull) toString {
    return [NSString stringWithFormat:@"str x%d, [sp, #-8]!", [self reg]];
}
@end

@implementation SubSpInstruction
- (instancetype _Nonnull) initWithImm:(int)imm {
    self = [super init];
    if (self) {
        [self setImm:imm];
    }
    return self;
}

- (NSString * _Nonnull)toString {
    return [NSString stringWithFormat:@"sub sp, sp, #%d", [self imm]];
}
@end

@implementation AddSpInstruction
- (instancetype _Nonnull) initWithImm:(int)imm {
    self = [super init];
    if (self) {
        [self setImm:imm];
    }
    return self;
}

- (NSString * _Nonnull)toString {
    return [NSString stringWithFormat:@"add sp, sp, #%d", [self imm]];
}
@end

@implementation StrRegSpInstruction
- (instancetype _Nonnull) initWithReg:(short)reg offset:(int)offset {
    self = [super init];
    if (self) {
        [self setReg:reg];
        [self setOffset:offset];
    }
    return self;
}

- (NSString * _Nonnull)toString {
    return [NSString stringWithFormat:@"str x%d, [sp, #%d]", [self reg], [self offset]];
}
@end

@implementation Assembler
+ (Assembler * _Nonnull)singleton {
    static Assembler* _singleton;
    static dispatch_once_t oncePredicate;
    dispatch_once(&oncePredicate, ^{
        _singleton = [[Assembler alloc] init];
    });
    return _singleton;
}

- (ks_err)assemble:(NSArray<Instruction *> * _Nonnull) instructions result:(Assembled* _Nonnull) result {
    ks_err error = KS_ERR_OK;
    void* engine;
    if ([self engine] == NULL) {
        error = ks_open(KS_ARCH_ARM64, KS_MODE_LITTLE_ENDIAN, (ks_engine **)&engine);
        if (error != KS_ERR_OK) {
            return error;
        }
        [self setEngine:engine];
    }
    NSMutableArray* instructionsStr = [NSMutableArray array];
    [instructions enumerateObjectsUsingBlock:^(Instruction * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        [instructionsStr addObject:[obj toString]];
    }];
    NSString* code = [instructionsStr componentsJoinedByString:@"\n"];
    const char* codeStr = [code cStringUsingEncoding:NSUTF8StringEncoding];
    os_log(OS_LOG_DEFAULT, "assembling %{public}s", codeStr);
    size_t count;
    unsigned char *encoded;
    size_t size;
    error = ks_asm([self engine], codeStr, 0, &encoded, &size, &count);
    if (error != KS_ERR_OK) {
        return error;
    }
    Assembled assembled = {
        .count = count,
        .encoded = encoded,
        .size = size
    };
    *result = assembled;
    return KS_ERR_OK;
}
@end

