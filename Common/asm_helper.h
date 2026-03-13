#ifndef asm_helper_h
#define asm_helper_h

#include <keystone/keystone.h>
#import <Foundation/Foundation.h>


typedef struct _Assembled {
    size_t count;
    unsigned char* _Nonnull encoded;
    size_t size;
} Assembled;

@interface Instruction : NSObject
- (NSString* _Nonnull) toString;
@end

@interface Movz16Instruction : Instruction
@property short reg;
@property unsigned short arg;
- (instancetype _Nonnull) initWithReg:(short)reg arg:(unsigned short)arg;
@end

@interface Movk16Instruction : Instruction
@property short reg;
@property unsigned short arg;
@property short offset;
- (instancetype _Nonnull) initWithReg:(short)reg arg:(unsigned short)arg offset:(int)offset;
@end

@interface Mov64Instruction : Instruction
@property short reg;
@property unsigned long long arg;
- (instancetype _Nonnull) initWithReg:(short)reg arg:(unsigned long long)arg;
@end

@interface CallRegInstruction : Instruction
@property short reg;
- (instancetype _Nonnull) initWithReg:(short)reg;
@end

@interface IndirectJumpRegInstruction : Instruction
@property short reg;
- (instancetype _Nonnull) initWithReg:(short)reg;
@end

@interface RetInstruction : Instruction
@end

@interface BrkInstruction : Instruction
@end

@interface PushRegInstruction : Instruction
@property short reg;
- (instancetype _Nonnull) initWithReg:(short)reg;
@end

@interface SubSpInstruction : Instruction
@property int imm;
- (instancetype _Nonnull) initWithImm:(int)imm;
@end

@interface AddSpInstruction : Instruction
@property int imm;
- (instancetype _Nonnull) initWithImm:(int)imm;
@end

@interface StrRegSpInstruction : Instruction
@property short reg;
@property int offset;
- (instancetype _Nonnull) initWithReg:(short)reg offset:(int)offset;
@end

@interface Assembler : NSObject

@property void* _Nullable engine;

+ (Assembler * _Nonnull)singleton;

- (ks_err)assemble:(NSArray<Instruction *> * _Nonnull) instructions result:(Assembled* _Nonnull) result;
@end
#endif /* asm_helper_h */
