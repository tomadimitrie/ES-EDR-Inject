.arch armv8-a
.extern _cdispatcher
.extern _killproc
.globl _asmdispatcher
.balign 4
_asmdispatcher:
// x9 - hook index
// x10 - stolen bytes
  stp x29, x30, [sp, #-16]!
  mov x29, sp

  stp x0,  x1,  [sp, #-16]!
  stp x2,  x3,  [sp, #-16]!
  stp x4,  x5,  [sp, #-16]!
  stp x6,  x7,  [sp, #-16]!
  stp x8,  x9,  [sp, #-16]!
  stp x10, x11, [sp, #-16]!
  mov x14, x9
  mov x15, lr
  bl _cdispatcher
  cmp x0, 1
  b.ne kill
  ldp x10, x11, [sp], #16
  ldp x8,  x9,  [sp], #16
  ldp x6,  x7,  [sp], #16
  ldp x4,  x5,  [sp], #16
  ldp x2,  x3,  [sp], #16
  ldp x0,  x1,  [sp], #16
  ldp x29, x30, [sp], #16
  br x10
  // call original function

kill:
  // kill process
  b _killproc
