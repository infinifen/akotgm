dbg_ax_hex:
    push ax
    push bx

    mov bx, ax
    and ax, 0xf000
    shr ax, 12
    call hexit_to_ascii
    out 0xe9, al
    mov ax, bx
    and ax, 0xf00
    shr ax, 8
    call hexit_to_ascii
    out 0xe9, al
    mov ax, bx
    and ax, 0xf0
    shr ax, 4
    call hexit_to_ascii
    out 0xe9, al
    mov ax, bx
    and ax, 0xf
    call hexit_to_ascii
    out 0xe9, al
    mov al, 10
    out 0xe9, al

    pop bx
    pop ax
    ret

hexit_to_ascii:
    cmp al, 10
    jae .letter
    add al, '0'-'A'+10
.letter:
    add al, 'A'-10
    ret
