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
    ; mov ax, word [es:32]
    ; mov [cs:original_irq0], ax
    ; mov ax, word [es:34]
    ; mov [cs:original_irq0 + 2], ax
    mov word [es:0x70], frame_irq
    mov word [es:0x72], 0x1000
    sti

    jmp $

frame_irq:
    push ax
    push bx
    push es
    mov ax, 0xb800
    mov es, ax
    ;; add to global ticks dword
    mov bx, word [cs:GLOBAL_TICKS]
    add bx, 1
    mov word [cs:GLOBAL_TICKS], bx
    adc word [cs:GLOBAL_TICKS + 2], 0

    shl bx, 1
    mov byte [es:bx], '*'
    mov byte [es:bx + 1], 7
.end:
    pop es
    pop bx
    pop ax
    iret
    ;jmp far [original_irq0]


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
