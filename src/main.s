; open flag
%define O_RDONLY 0

section .rodata
	; constant strings
	usage_string db `usage: 0x49 <filename>\n`, 0
	usage_string_len equ $ - usage_string - 1

	open_error_string db `unable to open file!\n`, 0
	open_error_string_len equ $ - open_error_string - 1

	file_mode db "r", 0

	hex db "0123456789abcdef"

section .bss
	fd resd 1
	read_buffer resb 4096
	dump_str resb 58 ; just enough for 1 line + '\n'
	; no need for \0 since were supplying the length to write syscall
	num_buffer resd 1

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

; arg1: number to dump
dump_file_offset:
	push ebp
	mov ebp, esp
	push ebx

	mov eax, dword [ebp+8]
	mov ecx, dword [num_buffer]
	shl ecx, 12
	add eax, ecx
	xor ecx, ecx
	.dump_offset_loop:
		cmp ecx, 8
		je .dump_offset_loop_done

		mov ebx, eax
		shr ebx, 28
		mov dl, byte [hex+ebx]
		mov byte [dump_str+ecx], dl

		shl eax, 4
		inc ecx
		jmp .dump_offset_loop
	.dump_offset_loop_done:

	pop ebx
	pop ebp
	ret

; arg1: starting file offset
; arg2: amt of bytes in buffer
dump_line:
	push ebp
	mov ebp, esp
	push esi
	mov esi, 11 ; string position of nibble

	push dword [ebp+8]
	call dump_file_offset
	add esp, 4

	mov eax, dword [ebp+8]

	xor ecx, ecx
	xor edx, edx
	.dump_line_loop:
		cmp ecx, 16
		je .dump_line_loop_done
		cmp ecx, dword [ebp+12]
		je .dump_line_loop_done

		mov dl, byte [read_buffer+eax]
		and dl, 0xf
		mov dl, byte [hex+edx]
		mov byte [dump_str+esi], dl
		dec esi
		mov dl, byte [read_buffer+eax]
		shr dl, 4
		mov dl, byte [hex+edx]
		mov byte [dump_str+esi], dl

		add esi, 4
		inc eax

		inc ecx
		jmp .dump_line_loop
	.dump_line_loop_done:

	; if ecx < 16 then we need to clear the rest of the line
	; character position is already in esi
	cmp ecx, 16
	je .dump_line_end
	.line_clear_loop:
		cmp ecx, 16
		je .line_clear_loop_end
		mov byte [dump_str+esi], ' '
		dec esi
		mov byte [dump_str+esi], ' '
		add esi, 4
		inc ecx
		jmp .line_clear_loop
	.line_clear_loop_end:

	.dump_line_end:
	pop esi
	pop ebp
	ret

; arg1: buffer size
dump_buffer:
	push ebp
	mov ebp, esp

	push dword [ebp+8]
	push 0
	call dump_line
	add esp, 8

	push dword 58
	push dump_str
	call write_stdout
	add esp, 8

	mov ecx, dword [ebp+8]
	sub ecx, 16
	mov edx, 16
	.dump_loop:
		cmp ecx, 0
		jle .dump_loop_done

		; saving
		push ecx
		push edx

		push ecx
		push edx
		call dump_line
		add esp, 8

		push dword 58
		push dump_str
		call write_stdout
		add esp, 8

		; restoring
		pop edx
		pop ecx

		sub ecx, 16
		add edx, 16
		jmp .dump_loop
	.dump_loop_done:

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

	mov byte [dump_str + 8], ':' ; this will never change
	mov byte [dump_str + 57], 10 ; newline
	mov byte [dump_str + 58], 0 ; null-terminator
	mov ecx, 9 ; 15 times + 3
	.dump_str_init_loop:
		cmp ecx, 54
		jg .dump_str_init_loop_done

		mov byte [dump_str + ecx], ' '
		add ecx, 3
		jmp .dump_str_init_loop
	.dump_str_init_loop_done:

	mov eax, 3 ; read syscall
	mov ebx, dword [fd]
	mov ecx, read_buffer
	mov edx, 4096
	int 0x80
	.reading_loop:
		cmp eax, 0
		je .reading_loop_done

		push eax
		call dump_buffer
		add esp, 4

		inc dword [num_buffer]

		mov eax, 3 ; read syscall
		mov ebx, dword [fd]
		mov ecx, read_buffer
		mov edx, 4096
		int 0x80

		jmp .reading_loop
	.reading_loop_done:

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