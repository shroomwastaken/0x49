section .data
	usage_string db `usage: 0x49 <filename>\n`, 0
	usage_string_len equ $ - usage_string - 1

section .text
global _start

; arg1: char* buf
; arg2: size_t count
write_stdout:
	push ebp
	mov ebp, esp
	push ebx

	mov eax, 4              ; write syscall
	mov ebx, 1              ; fd (stdout)
	mov ecx, dword [ebp+8]  ; char* buf
	mov edx, dword [ebp+12] ; size_t count
	int 0x80                ; syscall

	pop ebx
	pop ebp
	ret

_start:
	and esp, -16 ; align stack to 16-byte boundary

	sub esp, 8
	push usage_string_len
	push usage_string
	call write_stdout
	add esp, 16
exit:
	mov eax, 1 ; exit syscall
	mov ebx, 0 ; return code
	int 0x80