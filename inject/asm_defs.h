#ifndef asm_defs_h
#define asm_defs_h

extern "C" void asmdispatcher(void);

extern "C" int cdispatcher(
    void* arg1,
    void* arg2,
    void* arg3,
    void* arg4,
    void* arg5,
    void* arg6,
    void* arg7,
    void* arg8
);

extern "C" void callorig(void* stolenBytes);

extern "C" void killproc(void);

#define ASM_INSTRUCTION_SIZE 4

#endif /* asm_defs_h */
