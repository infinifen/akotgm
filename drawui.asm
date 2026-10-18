TILE_SIZE equ 8
TILE_SEGMENT equ 0x2000


;;; prepare segment registers for drawing ui tiles.
;;; NOTE: this leaves behind 4 bytes on the stack!
;;; clobbers ax, cx
prepare_drawui:
    xchg bx, bx
    pop cx                      ; pop return address into cx
    push ds
    mov ax, TILE_SEGMENT
    mov ds, ax
    push es
    mov ax, 0xa000
    mov es, ax
    jmp cx                      ; """ret"""


;;; si = source tile
;;; di = dest tile
;;; requires that prepare_draw was called beforehand
draw_tile:
    push cx
    mov ax, TILE_SIZE
    ; si/di already set
.rowloop:
    mov cx, TILE_SIZE
    rep movsb
    add di, SCREEN_WIDTH - TILE_SIZE
    dec ax
    jnz .rowloop
    pop cx
    ret

exit_drawui:
    pop cx
    pop es
    pop ds
    jmp cx
