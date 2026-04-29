; -----------------------------------------------------------------------------
; macros.inc
; Small constants and helper macros shared by the benchmark source files.
; NASM syntax, Linux x86-64 system-call numbers.
; -----------------------------------------------------------------------------

%ifndef MACROS_INC
%define MACROS_INC

%define SYS_READ   0
%define SYS_WRITE  1
%define SYS_EXIT   60

%define STDIN      0
%define STDOUT     1
%define STDERR     2

; PRINT_LITERAL label, length
; Expands to a Linux write(1, label, length) system call.
; rax = syscall number, rdi = fd, rsi = buffer address, rdx = byte count.
%macro PRINT_LITERAL 2
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    lea rsi, [rel %1]
    mov rdx, %2
    syscall
%endmacro

%endif
