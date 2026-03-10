org 0x0000
bits 16
cpu 286

test_stage2:
    ;; set up stack
    mov ax, 0x50
    mov ss, ax
    mov sp, 0x7000              ; should go up to 0x7500 which is not all the memory but w/e
    mov ax, 0x1000
    mov ds, ax
    mov ax, 0xB800
    mov es, ax
    mov si, test_str
    call puts
    xor bx, bx
    cli
    ;; set up PIT to interrupt at ~60 fps
    mov al, 0b00_11_010_0
    out 0x43, al
    mov al, 0xae
    out 0x40, al
    mov al, 0x4d
    out 0x40, al
    sti

    ;; test timer int
    xor ax, ax
    mov es, ax
    call PS2Init
    cli
    mov word [es:0x24], keyboard_irq_handler
    mov word [es:0x26], 0x1000
    call init_gameinput
    mov word [es:0x70], frame_irq
    mov word [es:0x72], 0x1000
    sti

.wait_till_modeset:
    cmp word [GLOBAL_TICKS], 300
    jb .wait_till_modeset

.set_mode_13h:
    mov ah, 0
    mov al, 13h
    int 10h

.test_boarddraw:
    call wait_till_frame
    mov ax, 0xa000
    mov es,ax
    mov al, byte [GlobalGameState.board]
    shl al, 5
    mov di, 320
    mov cx, 100
    rep stosb
    mov al, byte [GLOBAL_TICKS]
    and al, 0x1f
    mov byte [GlobalGameState.update + 0x0], 0
    jnz .skipblock
    xor byte [GlobalGameState.board + 0x0], 0x01
    mov byte [GlobalGameState.update + 0x0], 1
.skipblock:
    mov ax, word [gameinput.inputstate]
    and ax, 0x01
    mov [GlobalGameState.board + 0x12], ax
    mov [GlobalGameState.update + 0x12], 1

    call DrawBoard
.test_active:
    push word BLOCKKIND_WHITE
    push BlockShapes.J_180
    push word 5
    push word 5
    call draw_active_piece
    add sp, 8
    jmp .test_boarddraw

frame_irq:
    ;; add to global ticks dword
    add word [cs:GLOBAL_TICKS], 1
    adc word [cs:GLOBAL_TICKS + 2], 0
    iret

wait_till_frame:
    push ax
%ifdef DBG_FREE_FRAME_TIME
    push bx
    xor bx, bx
%endif
    mov ax, word [GLOBAL_TICKS]
.poll:
%ifdef DBG_FREE_FRAME_TIME
    inc bx
%endif
    cmp ax, word [GLOBAL_TICKS]
    je .poll

%ifdef DBG_FREE_FRAME_TIME
    mov ax, bx
    call dbg_ax_hex
    pop bx
%endif
    pop ax
    ret

test_str db 'akoTGM loaded.'
         db 0

puts:
    cld
    push es
    push di
    push ax
    mov ax, 0xb800
    mov es, ax
    xor di, di
.loadloop:
    lodsb
    or al, al
    jz .end
    stosb
    mov ax, 7
    stosb
    jmp .loadloop

.end:
    pop ax
    pop di
    pop es
    ret

%include 'draw.asm'
%include 'globals.asm'
%include 'keyboard.asm'
%include 'gameinput.asm'
%include 'debug.asm'
