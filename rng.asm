;;; an implementation of xoshiro128+
;;; original algorithm by David Blackman and Sebastiano Vigna (vigna@acm.org)

RngState equ 0xf200
RngState.s0 equ RngState
RngState.s1 equ RngState.s0 + 4
RngState.s2 equ RngState.s1 + 4
RngState.s3 equ RngState.s2 + 4


;;; this uses every general-purpose register and returns into dx:ax
rng_next:
    ;; const uint32_t result = s[0] + s[3];
    mov ax, word [RngState.s0]
    mov dx, word [RngState.s0 + 2]
    add ax, word [RngState.s3]
    adc dx, word [RngState.s3 + 2]
    ;; const uint32_t t = s[1] << 9;
    mov si, word [RngState.s1]
    mov di, word [RngState.s1 + 2]
    shl di, 9
    mov cx, si
    shr cx, 7
    or di, cx
    shl si, 9
    ;; di:si = t
    ;; s[2] ^= s[0]
    mov cx, word [RngState.s0]
    mov bx, word [RngState.s0 + 2]
    xor word [RngState.s2], cx
    xor word [RngState.s2 + 2], bx
    ;; s[3] ^= s[1]
    mov cx, word [RngState.s1]
    mov bx, word [RngState.s1 + 2]
    xor word [RngState.s3], cx
    xor word [RngState.s3 + 2], bx
    ;; s[1] ^= s[2]
    mov cx, word [RngState.s2]
    mov bx, word [RngState.s2 + 2]
    xor word [RngState.s1], cx
    xor word [RngState.s1 + 2], bx
    ;; s[0] ^= s[3]
    mov cx, word [RngState.s3]
    mov bx, word [RngState.s3 + 2]
    xor word [RngState.s0], cx
    xor word [RngState.s0 + 2], bx
    ;; s[2] ^= t
    xor word [RngState.s2], si
    xor word [RngState.s2 + 2], di
    ;; s[3] = rotl(s[3], 11);
    ;; inlined rotl11 here
    mov si, word [RngState.s3]
    mov di, word [RngState.s3 + 2]

    shl word [RngState.s3 + 2], 11
    mov cx, word [RngState.s3]
    shr cx, 5
    or word [RngState.s3 + 2], cx
    shl word [RngState.s3], 11
    ;; di:si >> 21
    ;; di is guaranteed to be 0 after this hence it's not used after
    shr di, 5
    mov si, di

    ;; or
    ;; word [RngState.s3 + 2] will not change
    or word [RngState.s3], si

    ;; return result
    ret
