# 0x49
hexdump utility written in x86 linux nasm assmebly completely from scratch.

## notes
all the functions i write will be cdecl compliant, with caller responsible for aligning the stack to a 16-byte boundary.

example:
```nasm
sub esp, 8 ; padding
push arg2
push arg1
call function
add esp, 16 ; cleaning up stack
```