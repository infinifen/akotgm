org 0x0000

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
    mov ax, 0xa000
    mov es, ax
    mov cx, 1024
    xor di, di
    mov al, 0x30
    rep stosb

    jmp $

frame_irq:
    ;; add to global ticks dword
    add word [cs:GLOBAL_TICKS], 1
    adc word [cs:GLOBAL_TICKS + 2], 0
    iret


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

GLOBAL_TICKS dd 0
