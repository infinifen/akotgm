RandomizerState equ 0xf280
RandomizerState.queue equ RandomizerState
RandomizerState.write_ptr equ RandomizerState.queue + RANDOMIZER_QUEUE_LENGTH
RandomizerState.is_first equ RandomizerState.write_ptr + 1
RANDOMIZER_QUEUE_LENGTH equ 4
RANDOMIZER_ROLLS equ 4

randomizer_init:
    ;; initial queue has ZZZZ, (np. it's effectively SZZS in TAP, see tetris.wiki)
    ;; this is *specific* to queue length = 4!
    mov word [RandomizerState.queue], 0x0505
    mov word [RandomizerState.queue + 2], 0x0505
    mov byte [RandomizerState.write_ptr], 0
    mov byte [RandomizerState.is_first], 1
    ret

randomizer_next:
    cld
    push bx
    push dx
    cmp byte [RandomizerState.is_first], 1
    je .first_piece

    ;; not the first piece here, dreadful division!!!
    push si
    push di
    push es
    mov ax, ds
    mov es, ax
    mov bx, RANDOMIZER_ROLLS
.try_roll_piece:
    push bx
    call rng_next
    pop bx
    call dbg_ax_hex
    and ax, 0x7
    jz .try_roll_piece
    dec ax
    ;; we have a piece candidate in ax now
    mov cx, RANDOMIZER_QUEUE_LENGTH
    mov di, RandomizerState.queue
    repne scasb
    or cx, cx
    jz .piece_ok
    dec bx
    jnz .try_roll_piece         ; if bx == 0 this will fall back and just use whatever it rolled. as we want it to

.piece_ok:
    mov si, word [RandomizerState.write_ptr]
    and si, RANDOMIZER_QUEUE_LENGTH - 1 ; queue length has to be 2^n and <256 here. sorry
    inc byte [RandomizerState.write_ptr]
    mov byte [RandomizerState.queue + si], al
    call dbg_ax_hex

    pop es
    pop di
    pop si
    pop dx
    pop bx
    ret

.first_piece:
    call rng_next
    mov byte [RandomizerState.is_first], 0
    ;; use 2 high bits of ax to decide, the available pieces are conveniently the first 4 so we can return that immediately
    shr ax, 14
    mov bl, byte [RandomizerState.write_ptr]
    xor bh, bh
    inc byte [RandomizerState.write_ptr]
    mov byte [RandomizerState.queue + bx], al
    pop dx
    pop bx
    ret
