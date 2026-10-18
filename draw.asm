;;; all drawing code should go in here


VGA_COLORS_TABLE:
    db 0x00                     ; black nothing
    db 0x28                     ; red I
    db 0x0b                     ; cyan T
    db 0x2a                     ; orange L
    db 0x20                     ; blue J
    db 0x24                     ; pink S
    db 0x31                     ; green Z
    db 0x2c                     ; yellow O
    db 0x0f                     ; white

;;; Board minos are 6x6 in size.
;;; Only minos that have the EngineState.update set for their index are actually updated, as an optimization of sorts.
DrawBoard:
.setup:
    push bp
    mov bp, sp
    sub sp, 8
    push es
    push bx
    push si
    push di
    xor bx, bx
    mov ax, 0xa000
    mov es, ax
    mov word [bp - 8], 0
.blockdrawloop:
    mov bx, word [bp - 8]
    cmp [EngineState.update + bx], 0
    je .nextblock
    ;; block is to be updated now
    mov al, byte [EngineState.board + bx]
    mov word [bp-4], bx
    mov word [bp-2], bx
    and word [bp-2], 0xf
    shr word [bp-4], 4

    ;; bp - 4 = y coord, bp - 2 = x coord
    call BlockKindToVGAColor
    mov word [bp-6], ax         ; save color
    ;; calculate base address in vga memory
    ;; vga_addr = LAYOUT_GAMEBOARD_OFFSET_X + MINO_SIZE * x + SCREEN_WIDTH * (LAYOUT_GAMEBOARD_OFFSET_Y + MINO_SIZE * y)
    mov ax, word [bp - 4]
    mov bx, word [bp - 2]
    push bx
    push ax
    ;; maybe change the calling convention or this one if we run outta cycles?
    call MinoXYToVGAMem         ; this returns result into di
    add sp, 4

    mov ax, word [bp - 6]
    call DrawMino

.nextblock:
    mov ax, word [bp - 8]
    inc ax
    ;; *cooould* use bcd instructions here?
    ;; i won't, unless need to optimize
    mov bx, ax
    and bx, 0xf
    cmp bx, BOARD_WIDTH
    jb .lower_half_is_fine
    add ax, BOARD_WIDTH_INTERNAL
    and ax, 0xfff0

.lower_half_is_fine:
    cmp ax, BOARD_HEIGHT*BOARD_WIDTH_INTERNAL
    mov word [bp - 8], ax
    jb .blockdrawloop

.end:
    pop di
    pop si
    pop bx
    pop es
    add sp, 8
    pop bp
    ret

;;; todo make this
;;; param: al, return: ax
BlockKindToVGAColor:
    push bx
    xor ah, ah
    mov bx, ax
    mov al, byte [VGA_COLORS_TABLE + bx]
    pop bx
    ret

;;; args on stack, ret in di for rep stosb
MinoXYToVGAMem:
    push bp
    mov bp, sp
    mov di, word [bp + 4]
    mov dx, di
    ;; this is specific to MINO_SIZE = 6.
    shl di, 2
    shl dx, 1
    add di, dx
    add di, LAYOUT_GAMEBOARD_OFFSET_Y
    ;; screen width is 320 (256+64), therefore we can just do this with 2 shifts
    mov dx, di
    shl di, 8
    shl dx, 6
    add di, dx
    mov ax, word [bp + 6]
    mov dx, ax
    shl ax, 2
    shl dx, 1
    add ax, dx
    add di, LAYOUT_GAMEBOARD_OFFSET_X
    add di, ax
    pop bp
    ret

;;; ax = vga color, di = vga address to start at
;;; clobbers cx and dx
DrawMino:
    cld
    push di
    mov dx, 0
.fill_loop:
    cmp dx, MINO_SIZE
    je .end
    mov cx, MINO_SIZE
    rep stosb
    inc dx
    add di, SCREEN_WIDTH - MINO_SIZE
    jmp .fill_loop

.end:
    pop di
    ret

;;; __cdecl-ish void draw_piece (int x, int y, struct BlockShape* shape, BlockKind kind)
draw_piece:
    push bp
    mov bp, sp
    ;; [bp+4] = x, +6 = y, +8 = shape

    mov cx, 4
    mov dx, word [bp+4]
    mov bx, word [bp+6]
    mov si, word [bp+8]
.draw_mino_loop:
    lodsw
    ;; al = dx ah = dy
    add al, dl
    add ah, bl
    push bx                     ; ueeurgh this is ugly
    push cx
    push dx
    push si
    xor bx, bx
    mov bl, al
    push bx
    mov bl, ah
    push bx
    call MinoXYToVGAMem
    add sp, 4
    mov ax, word [bp+10]
    call BlockKindToVGAColor
    call DrawMino
    pop si
    pop dx
    pop cx
    pop bx
    loop .draw_mino_loop

.end:
    pop bp
    ret

;;; possible optimization - cache the blockdef offset instead of recalculating every frame
draw_active_piece:
    mov al, [EngineState.state]
    and ax, 0x80
    jz .ret
    mov al, byte [EngineState.active_piece]
    call active_block_to_block_kind
    push ax
    call get_active_piece_blockdef
    push ax
    xor ah, ah
    mov al, byte [EngineState.active_piece_y]
    push ax
    mov al, byte [EngineState.active_piece_x]
    push ax
    call draw_piece
    add sp, 8
.ret:
    ret

draw_frame_preupdate:
    mov al, [EngineState.transient.active_piece_updated]
    or al, al
    jz .no_active_piece_update

    push word BLOCKKIND_CLEAR
    call get_pre_rotation_blockdef
    push ax
    xor ah, ah
    mov al, byte [EngineState.transient.prev_active_y]
    push ax
    mov al, byte [EngineState.transient.prev_active_x]
    push ax
    call draw_piece
    add sp, 8

.no_active_piece_update:
    ret

draw_frame:
    call DrawBoard
    call draw_active_piece
    xchg bx, bx
    call prepare_drawui
    mov si, VGAGFX.zero
    mov di, 0x0
    call draw_tile
    mov si, VGAGFX.one
    mov di, 0x8
    call draw_tile
    mov si, VGAGFX.two
    mov di, 0x10
    call draw_tile
    mov si, VGAGFX.three
    mov di, 0x18
    call draw_tile
    call exit_drawui
    ret

%include 'drawui.asm'
