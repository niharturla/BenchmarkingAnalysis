; -----------------------------------------------------------------------------
; algorithms.asm
; Benchmark target algorithms written in NASM x86-64 assembly.
;
; Linux/System V AMD64 calling convention:
;   Integer/pointer arguments arrive in: rdi, rsi, rdx, rcx, r8, r9.
;   Return values are placed in rax.
;   Caller-saved registers: rax, rcx, rdx, rsi, rdi, r8-r11.
;   Callee-saved registers: rbx, rbp, r12-r15.
;
; The benchmark driver calls these routines repeatedly while measuring CPU
; cycles with RDTSCP.
; -----------------------------------------------------------------------------

global linear_search
global binary_search
global bubble_sort
global insertion_sort
global memcopy_loop

section .text

; -----------------------------------------------------------------------------
; long linear_search(int64_t *array, uint64_t length, int64_t target)
;
; Walks through array[0..length-1] one element at a time.
; Returns the zero-based index of target, or -1 if target is not found.
; -----------------------------------------------------------------------------
linear_search:
    xor rcx, rcx                ; rcx = current index i = 0

.loop:
    cmp rcx, rsi                ; have we reached length?
    jae .not_found

    mov rax, [rdi + rcx * 8]    ; rax = array[i], each int64 is 8 bytes
    cmp rax, rdx                ; compare array[i] with target
    je .found

    inc rcx                     ; i++
    jmp .loop

.found:
    mov rax, rcx                ; return i
    ret

.not_found:
    mov rax, -1                 ; return -1
    ret

; -----------------------------------------------------------------------------
; long binary_search(int64_t *sorted_array, uint64_t length, int64_t target)
;
; Searches a sorted array by repeatedly cutting the search range in half.
; Returns the index of target, or -1 if target is not present.
; -----------------------------------------------------------------------------
binary_search:
    xor rcx, rcx                ; rcx = left = 0
    mov r8, rsi                 ; r8 = right = length

.loop:
    cmp rcx, r8                 ; while left < right
    jae .not_found

    mov r9, rcx                 ; r9 = left
    add r9, r8                  ; r9 = left + right
    shr r9, 1                   ; r9 = middle index

    mov rax, [rdi + r9 * 8]     ; rax = sorted_array[mid]
    cmp rax, rdx
    je .found
    jl .go_right                ; if array[mid] < target, search upper half

    mov r8, r9                  ; right = mid
    jmp .loop

.go_right:
    lea rcx, [r9 + 1]           ; left = mid + 1
    jmp .loop

.found:
    mov rax, r9
    ret

.not_found:
    mov rax, -1
    ret

; -----------------------------------------------------------------------------
; void bubble_sort(int64_t *array, uint64_t length)
;
; Repeatedly compares adjacent elements and swaps them when out of order.
; Simple but branch-heavy and slow for larger arrays: O(n^2).
; -----------------------------------------------------------------------------
bubble_sort:
    cmp rsi, 2
    jb .done                    ; length 0 or 1 is already sorted

    mov r8, rsi                 ; r8 = unsorted tail length

.outer:
    dec r8                      ; after each pass, largest item is at the end
    xor rcx, rcx                ; rcx = inner index j = 0

.inner:
    cmp rcx, r8
    jae .outer_check

    mov rax, [rdi + rcx * 8]        ; left  = array[j]
    mov rdx, [rdi + rcx * 8 + 8]    ; right = array[j + 1]
    cmp rax, rdx
    jle .no_swap

    mov [rdi + rcx * 8], rdx        ; swap adjacent values
    mov [rdi + rcx * 8 + 8], rax

.no_swap:
    inc rcx
    jmp .inner

.outer_check:
    cmp r8, 1
    ja .outer

.done:
    ret

; -----------------------------------------------------------------------------
; void insertion_sort(int64_t *array, uint64_t length)
;
; Builds a sorted prefix. For each new value, shifts larger previous values one
; slot to the right, then inserts the saved key.
; -----------------------------------------------------------------------------
insertion_sort:
    cmp rsi, 2
    jb .done

    mov rcx, 1                  ; rcx = i = 1

.outer:
    cmp rcx, rsi
    jae .done

    mov rax, [rdi + rcx * 8]    ; rax = key = array[i]
    mov r8, rcx                 ; r8 = j = i

.shift:
    test r8, r8                 ; stop if j == 0
    jz .insert

    mov rdx, [rdi + r8 * 8 - 8] ; rdx = array[j - 1]
    cmp rdx, rax
    jle .insert                 ; correct location found

    mov [rdi + r8 * 8], rdx     ; array[j] = array[j - 1]
    dec r8                      ; j--
    jmp .shift

.insert:
    mov [rdi + r8 * 8], rax     ; array[j] = key
    inc rcx
    jmp .outer

.done:
    ret

; -----------------------------------------------------------------------------
; void memcopy_loop(uint8_t *dst, const uint8_t *src, uint64_t bytes)
;
; Copies memory with an explicit byte loop rather than REP MOVSB, making the
; memory access pattern and loop overhead easy to see for beginners.
; -----------------------------------------------------------------------------
memcopy_loop:
    xor rcx, rcx                ; rcx = byte offset = 0

.loop:
    cmp rcx, rdx
    jae .done

    mov al, [rsi + rcx]         ; load one byte from src[offset]
    mov [rdi + rcx], al         ; store it into dst[offset]
    inc rcx
    jmp .loop

.done:
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
