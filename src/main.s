; open flag
%define O_RDONLY 0

section .data
	; constant strings
	usage_string db `usage: 0x49 <filename>\n`, 0
	usage_string_len equ $ - usage_string - 1

	open_error_string db `unable to open file!\n`, 0
	open_error_string_len equ $ - open_error_string - 1

	file_mode db "r", 0

section .bss
	fd resd 1
	read_buffer resb 4096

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
	mov ebp, esp

	cmp dword [ebp], 2
	je .arg_check_good

	push usage_string_len
	push usage_string
	call write_stdout
	add esp, 8

	push 1
	jmp exit

.arg_check_good:
	mov eax, 5 ; open syscall
	mov ebx, dword [ebp+8] ; char*, first command line argument
	mov ecx, O_RDONLY
	mov edx, file_mode
	int 0x80

	cmp eax, 0
	jge .opened

	push open_error_string_len
	push open_error_string
	call write_stdout
	add esp, 8

	push 1
	jmp exit

.opened:
	mov dword [fd], eax

	mov eax, 3 ; read syscall
	mov ebx, dword [fd]
	mov ecx, read_buffer
	mov edx, 4096
	int 0x80
	.reading_loop:
		cmp eax, 0
		je .reading_loop_end

		; hexdumping logic to go here

		mov eax, 3 ; read syscall
		mov ebx, dword [fd]
		mov ecx, read_buffer
		mov edx, 4096
		int 0x80

		jmp .reading_loop
	.reading_loop_end:

	mov eax, 6 ; close syscall
	mov ebx, dword [fd]
	int 0x80

	push 0
	jmp exit

; im gonna jmp to this and push the exit code to the stack
exit:
	mov eax, 1 ; exit syscall
	pop ebx
	int 0x80