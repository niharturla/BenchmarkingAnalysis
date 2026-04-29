; -----------------------------------------------------------------------------
; benchmark.asm
; Program entry point, timing harness, data setup, and Linux syscall printing.
;
; Build target: Linux x86-64, NASM syntax.
; This file deliberately avoids libc. It starts at _start, uses Linux syscalls
; for output/exit, and uses RDTSCP to read CPU cycle counters.
; -----------------------------------------------------------------------------

%include "include/macros.inc"

global _start

extern linear_search
extern binary_search
extern bubble_sort
extern insertion_sort
extern memcopy_loop

section .data
    title db "Low-Level Performance Benchmark Tool", 10
    title_len equ $ - title

    header db "Algorithm                 Iterations      Total cycles        Avg cycles/run", 10
    header_len equ $ - header

    line db "-------------------------------------------------------------------------------", 10
    line_len equ $ - line

    label_linear db "Linear search"
    label_linear_len equ $ - label_linear

    label_binary db "Binary search"
    label_binary_len equ $ - label_binary

    label_bubble db "Bubble sort"
    label_bubble_len equ $ - label_bubble

    label_insertion db "Insertion sort"
    label_insertion_len equ $ - label_insertion

    label_memcpy db "Memory copy loop"
    label_memcpy_len equ $ - label_memcpy

    spaces db "                                "
    newline db 10

    search_iterations dq 1000000
    sort_iterations dq 10000
    copy_iterations dq 200000

    array_len equ 64
    copy_bytes equ 1024

    ; Sorted data for searches. The target value is near the end so linear
    ; search performs many comparisons, while binary search stays logarithmic.
    sorted_values dq 1, 4, 7, 9, 13, 18, 21, 26
                  dq 30, 35, 39, 44, 49, 55, 60, 64
                  dq 70, 75, 81, 88, 92, 98, 105, 111
                  dq 118, 124, 130, 137, 142, 148, 153, 159
                  dq 165, 171, 178, 184, 190, 197, 203, 209
                  dq 216, 222, 229, 235, 241, 248, 254, 260
                  dq 267, 273, 280, 286, 292, 299, 305, 311
                  dq 318, 324, 331, 337, 343, 350, 356, 999

    ; Reverse-ish data gives the sorting algorithms real work every iteration.
    unsorted_values dq 99, 12, 83, 7, 64, 41, 28, 75
                    dq 3, 91, 52, 18, 67, 36, 44, 1
                    dq 87, 23, 70, 10, 58, 32, 95, 5
                    dq 79, 47, 15, 62, 25, 89, 39, 54
                    dq 8, 72, 30, 96, 21, 60, 45, 13
                    dq 84, 34, 68, 2, 77, 50, 19, 93
                    dq 27, 56, 11, 81, 42, 66, 6, 100
                    dq 31, 74, 16, 88, 49, 63, 24, 38

section .bss
    number_buffer resb 32       ; scratch space for decimal integer printing
    work_array resq array_len   ; sort destination reset before each sort
    copy_src resb copy_bytes
    copy_dst resb copy_bytes
    cycle_start resq 1
    cycle_total resq 1
    cycle_avg resq 1

section .text

; -----------------------------------------------------------------------------
; _start
; Linux process entry point. There is no C runtime here.
; -----------------------------------------------------------------------------
_start:
    call init_copy_source

    PRINT_LITERAL title, title_len
    PRINT_LITERAL header, header_len
    PRINT_LITERAL line, line_len

    call bench_linear_search
    lea rdi, [rel label_linear]
    mov rsi, label_linear_len
    mov rdx, [rel search_iterations]
    mov rcx, [rel cycle_total]
    mov r8, [rel cycle_avg]
    call print_result

    call bench_binary_search
    lea rdi, [rel label_binary]
    mov rsi, label_binary_len
    mov rdx, [rel search_iterations]
    mov rcx, [rel cycle_total]
    mov r8, [rel cycle_avg]
    call print_result

    call bench_bubble_sort
    lea rdi, [rel label_bubble]
    mov rsi, label_bubble_len
    mov rdx, [rel sort_iterations]
    mov rcx, [rel cycle_total]
    mov r8, [rel cycle_avg]
    call print_result

    call bench_insertion_sort
    lea rdi, [rel label_insertion]
    mov rsi, label_insertion_len
    mov rdx, [rel sort_iterations]
    mov rcx, [rel cycle_total]
    mov r8, [rel cycle_avg]
    call print_result

    call bench_memcopy
    lea rdi, [rel label_memcpy]
    mov rsi, label_memcpy_len
    mov rdx, [rel copy_iterations]
    mov rcx, [rel cycle_total]
    mov r8, [rel cycle_avg]
    call print_result

    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall

; -----------------------------------------------------------------------------
; read_tsc
; Reads the CPU timestamp counter with RDTSCP.
;
; RDTSCP returns:
;   edx:eax = 64-bit timestamp counter
;   ecx     = auxiliary CPU/core id info
; We combine edx:eax into rax. LFENCE helps keep nearby instructions ordered.
; -----------------------------------------------------------------------------
read_tsc:
    lfence
    rdtscp
    shl rdx, 32
    or rax, rdx
    lfence
    ret

; -----------------------------------------------------------------------------
; finish_timer
; Input:
;   rbx = iteration count
; Uses cycle_start to compute:
;   cycle_total = end - start
;   cycle_avg   = cycle_total / iterations
; -----------------------------------------------------------------------------
finish_timer:
    call read_tsc
    sub rax, [rel cycle_start]
    mov [rel cycle_total], rax

    xor rdx, rdx                ; div uses rdx:rax / operand
    div rbx
    mov [rel cycle_avg], rax
    ret

; -----------------------------------------------------------------------------
; Benchmark: linear search.
; The result is XORed into r12 so the CPU cannot freely discard the call.
; -----------------------------------------------------------------------------
bench_linear_search:
    push rbx
    push r12

    mov rbx, [rel search_iterations]
    xor r12, r12
    call read_tsc
    mov [rel cycle_start], rax

.loop:
    lea rdi, [rel sorted_values]
    mov rsi, array_len
    mov rdx, 999
    call linear_search
    xor r12, rax
    dec rbx
    jnz .loop

    mov rbx, [rel search_iterations]
    call finish_timer

    pop r12
    pop rbx
    ret

; -----------------------------------------------------------------------------
; Benchmark: binary search.
; -----------------------------------------------------------------------------
bench_binary_search:
    push rbx
    push r12

    mov rbx, [rel search_iterations]
    xor r12, r12
    call read_tsc
    mov [rel cycle_start], rax

.loop:
    lea rdi, [rel sorted_values]
    mov rsi, array_len
    mov rdx, 999
    call binary_search
    xor r12, rax
    dec rbx
    jnz .loop

    mov rbx, [rel search_iterations]
    call finish_timer

    pop r12
    pop rbx
    ret

; -----------------------------------------------------------------------------
; Benchmark: bubble sort.
; Each run copies the original unsorted array into work_array, then sorts it.
; That keeps every timed sort working on the same data distribution.
; -----------------------------------------------------------------------------
bench_bubble_sort:
    push rbx
    push r12

    mov rbx, [rel sort_iterations]
    xor r12, r12
    call read_tsc
    mov [rel cycle_start], rax

.loop:
    call reset_work_array
    lea rdi, [rel work_array]
    mov rsi, array_len
    call bubble_sort
    xor r12, [rel work_array]   ; consume output to discourage dead-code removal
    dec rbx
    jnz .loop

    mov rbx, [rel sort_iterations]
    call finish_timer

    pop r12
    pop rbx
    ret

; -----------------------------------------------------------------------------
; Benchmark: insertion sort.
; -----------------------------------------------------------------------------
bench_insertion_sort:
    push rbx
    push r12

    mov rbx, [rel sort_iterations]
    xor r12, r12
    call read_tsc
    mov [rel cycle_start], rax

.loop:
    call reset_work_array
    lea rdi, [rel work_array]
    mov rsi, array_len
    call insertion_sort
    xor r12, [rel work_array]
    dec rbx
    jnz .loop

    mov rbx, [rel sort_iterations]
    call finish_timer

    pop r12
    pop rbx
    ret

; -----------------------------------------------------------------------------
; Benchmark: memory copy loop.
; -----------------------------------------------------------------------------
bench_memcopy:
    push rbx
    push r12

    mov rbx, [rel copy_iterations]
    xor r12, r12
    call read_tsc
    mov [rel cycle_start], rax

.loop:
    lea rdi, [rel copy_dst]
    lea rsi, [rel copy_src]
    mov rdx, copy_bytes
    call memcopy_loop
    xor r12b, [rel copy_dst]
    dec rbx
    jnz .loop

    mov rbx, [rel copy_iterations]
    call finish_timer

    pop r12
    pop rbx
    ret

; -----------------------------------------------------------------------------
; reset_work_array
; Copies unsorted_values into work_array using 64-bit loads/stores.
; -----------------------------------------------------------------------------
reset_work_array:
    xor rcx, rcx
    lea r8, [rel unsorted_values]
    lea r9, [rel work_array]

.loop:
    cmp rcx, array_len
    jae .done
    mov rax, [r8 + rcx * 8]
    mov [r9 + rcx * 8], rax
    inc rcx
    jmp .loop

.done:
    ret

; -----------------------------------------------------------------------------
; init_copy_source
; Fills copy_src with a deterministic byte pattern.
; -----------------------------------------------------------------------------
init_copy_source:
    xor rcx, rcx
    lea r8, [rel copy_src]

.loop:
    cmp rcx, copy_bytes
    jae .done
    mov rax, rcx
    and rax, 255
    mov [r8 + rcx], al
    inc rcx
    jmp .loop

.done:
    ret

; -----------------------------------------------------------------------------
; print_result(label_ptr, label_len, iterations, total_cycles, avg_cycles)
;
; Inputs:
;   rdi = label pointer
;   rsi = label length
;   rdx = iterations
;   rcx = total cycles
;   r8  = average cycles per run
; -----------------------------------------------------------------------------
print_result:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov r12, rdx                ; preserve numeric fields across syscalls
    mov r13, rcx
    mov r14, r8
    mov r15, rsi                ; preserve label length for column padding

    mov rax, SYS_WRITE          ; print algorithm label
    mov rdx, rsi
    mov rsi, rdi
    mov rdi, STDOUT
    syscall

    mov rdi, 26                 ; pad label column to 26 characters
    sub rdi, r15
    call print_spaces

    mov rdi, r12
    call print_u64
    mov rdi, 16
    call print_spaces

    mov rdi, r13
    call print_u64
    mov rdi, 20
    call print_spaces

    mov rdi, r14
    call print_u64
    PRINT_LITERAL newline, 1

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; -----------------------------------------------------------------------------
; print_spaces(count)
; Prints count spaces. The data section contains a long enough literal block.
; -----------------------------------------------------------------------------
print_spaces:
    test rdi, rdi
    jle .done

    mov rdx, rdi
    cmp rdx, 32
    jbe .write
    mov rdx, 32

.write:
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    lea rsi, [rel spaces]
    syscall

.done:
    ret

; -----------------------------------------------------------------------------
; print_u64(value)
; Converts an unsigned 64-bit integer to decimal ASCII and writes it.
; -----------------------------------------------------------------------------
print_u64:
    push rbx
    push r12

    mov rax, rdi
    lea r12, [rel number_buffer + 32] ; write digits backwards from buffer end
    mov rbx, 10

    cmp rax, 0
    jne .convert

    dec r12
    mov byte [r12], '0'
    jmp .write

.convert:
    xor rdx, rdx
    div rbx                     ; rax = quotient, rdx = remainder 0..9
    add dl, '0'
    dec r12
    mov [r12], dl
    test rax, rax
    jnz .convert

.write:
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, r12
    lea rdx, [rel number_buffer + 32]
    sub rdx, r12
    syscall

    pop r12
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
