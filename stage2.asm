;org 0x0000
bits 16
cpu 386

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
    cli
    call PS2Init
    mov word [es:0x24], keyboard_irq_handler
    mov word [es:0x26], 0x1000
    call init_gameinput
    mov word [es:0x70], frame_irq
    mov word [es:0x72], 0x1000
    sti

.seed_rng:
    ;; seed lower bits with time
    mov ax, 0
    int 0x1a
    ;; cx:dx are tick counter
    mov word [RngState.s0], dx
    mov word [RngState.s0 + 2], cx
    shl cx, 4
    xor word [RngState.s0], cx
    shl dx, 5
    xor word [RngState.s0 + 2], dx
    ;; this is uhh,, still just 32 bits out of the 128 we should have
    ;; let's use the date
    mov ah, 0x2a
    int 0x21
    mov word [RngState.s2 + 2], dx
    mov word [RngState.s2], cx


.wait_till_modeset:
    ;; scramble the rng here because why not
    call rng_next
    cmp word [GLOBAL_TICKS], 2
    jb .wait_till_modeset

.set_mode_13h:
    mov ah, 0
    mov al, 13h
    int 10h

    call engine_init
    mov byte [EngineState.state], PLAYSTATE_PIECEACTIVE
    mov byte [EngineState.active_piece], 6
    mov byte [EngineState.active_piece_rotstate], 3
    mov ax, 0xa000
    mov es, ax

main_game_loop:
    call wait_till_frame
    call draw_frame_preupdate
    call gameinput_cycle
    call engine_frame
    mov ax, 0x1234
    call dbg_ax_hex
    call draw_frame
    jmp main_game_loop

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
%include 'engine.asm'
%include 'rng.asm'
%include 'randomizer.asm'
