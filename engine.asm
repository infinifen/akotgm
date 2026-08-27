BOARD_SIZE equ BOARD_HEIGHT*BOARD_WIDTH_INTERNAL

EngineState equ 0xe000

EngineState.board equ EngineState
EngineState.update equ EngineState.board + BOARD_HEIGHT*BOARD_WIDTH_INTERNAL
EngineState.state equ EngineState.update + BOARD_HEIGHT*BOARD_WIDTH_INTERNAL
EngineState.transition_timer equ EngineState.state + 1
EngineState.next_state equ EngineState.transition_timer + 2
EngineState.active_piece equ EngineState.next_state + 1
EngineState.active_piece_x equ EngineState.active_piece + 1
EngineState.active_piece_y_frac equ EngineState.active_piece_x + 1
EngineState.active_piece_y equ EngineState.active_piece_y_frac + 1
EngineState.active_piece_rotstate equ EngineState.active_piece_y + 1
EngineState.active_piece_lockdelay equ EngineState.active_piece_rotstate + 1
EngineState.das_charge equ EngineState.active_piece_lockdelay + 1 ; signed
EngineState.level equ EngineState.das_charge + 1 ; this is a word
EngineState.start_tick equ EngineState.level + 2 ; this is a dword

EngineState.transient equ 0xee00
EngineState.transient.active_piece_updated equ EngineState.transient
EngineState.transient.prev_active_x equ EngineState.transient.active_piece_updated + 1
EngineState.transient.prev_active_y_frac equ EngineState.transient.prev_active_x + 1
EngineState.transient.prev_active_y equ EngineState.transient.prev_active_y_frac + 1
EngineState.transient.prev_piece equ EngineState.transient.prev_active_y + 1
EngineState.transient.prev_rotstate equ EngineState.transient.prev_piece + 1
EngineState.transient.full_lines equ EngineState.transient.prev_rotstate + 1 ; this is 4 bytes for 4 possible new full lines


engine_init:
    push es
    push di
    mov ax, 0x1000
    mov es, ax
    xor ax, ax

    mov di, EngineState.board
    mov cx, BOARD_SIZE
    rep stosb
    mov di, EngineState.update
    mov cx, BOARD_SIZE
    rep stosb

    mov byte [EngineState.state], 0
    mov word [EngineState.transition_timer], -1
    mov byte [EngineState.next_state], 0
    mov byte [EngineState.active_piece], 0
    mov byte [EngineState.active_piece_x], 0
    mov word [EngineState.active_piece_y_frac], 0
    mov byte [EngineState.active_piece_rotstate], 0
    mov byte [EngineState.active_piece_lockdelay], 0
    mov byte [EngineState.das_charge], 0
    mov byte [EngineState.level], 0
;; TODO: read in tick count
    mov word [EngineState.start_tick], 0
    mov word [EngineState.start_tick + 2], 0
    call randomizer_init

    pop di
    pop es
    ret

engine_reset_transients:
    mov byte [EngineState.transient.active_piece_updated], 0
    mov al, byte [EngineState.active_piece_x]
    mov [EngineState.transient.prev_active_x], al
    mov ax, word [EngineState.active_piece_y_frac]
    mov [EngineState.transient.prev_active_y_frac], ax
    mov al, byte [EngineState.active_piece]
    mov [EngineState.transient.prev_piece], al
    mov al, byte [EngineState.active_piece_rotstate]
    mov [EngineState.transient.prev_rotstate], al
    ret

engine_charge_das:
    xor bx, bx
    mov al, byte [gameinput.socd_direction]
    cmp byte [EngineState.das_charge], 0
    jl .das_left
    jg .das_right
.charge_according_to_direction:
    cmp al, gameinput.mask.right
    jne .right_not_pressed
    mov bl, 1
.right_not_pressed:
    cmp al, gameinput.mask.left
    jne .left_not_pressed
    mov bl, -1
.left_not_pressed:
    add byte [EngineState.das_charge], bl
    jno .not_max_charge
    ;; we overflowed, let's just. undo what we screwed up
    neg bl
    add byte [EngineState.das_charge], bl
.not_max_charge:
    ret

.das_left:
    cmp al, gameinput.mask.left
    je .charge_according_to_direction
    mov byte [EngineState.das_charge], 0
    jmp .charge_according_to_direction

.das_right:
    cmp al, gameinput.mask.right
    je .charge_according_to_direction
    mov byte [EngineState.das_charge], 0
    jmp .charge_according_to_direction



;;; the heart of the engine.
;;; the basic operation is as follows:
;;; do state transition if applicable
;;;   if state transition happened, call some kind of on_state_change procedure
;;; read input
;;; charge das if applicable
;;; engine will be forced 1arr for now so we're choosing not to worry about arr
;;;
engine_frame:
    mov ah, byte [EngineState.state]
    mov al, byte [EngineState.next_state]
    mov ax, word [EngineState.transition_timer]
    call engine_reset_transients
    cmp word [EngineState.transition_timer], 0
    jb .dont_decrease_trans_timer
    dec word [EngineState.transition_timer]
    jz .state_transition

.dont_decrease_trans_timer:

.after_state_transition:
    mov al, byte [EngineState.state]
    and ax, 0x40                ; check if das can be charged
    jz .post_das_charge
    call engine_charge_das


.post_das_charge:
    mov al, byte [EngineState.state]
    and al, 0x80                ; check if piece can be moved
    jz .no_piece_movement
    call engine_handle_rotation
    call engine_apply_gravity
    call engine_handle_movement
    call engine_update_grounded

.no_piece_movement:
    ret

.state_transition:
    mov ax, 0xaaaa
    call dbg_ax_hex
    mov al, byte [EngineState.next_state]
    mov byte [EngineState.state], al
    call engine_on_state_transition
    jmp .after_state_transition


engine_on_state_transition:
    mov bl, byte [EngineState.state]
    xor bh, bh
    and bx, 0xf
    shl bx, 1
    mov ax, engine_state_transition_callbacks
    add bx, ax
    mov bx, word [bx]
    xchg bx, bx
    jmp bx

engine_state_transition_callbacks:
    ;; 0x00 = pregame
    dw engine_state_enter_pregame
    ;; 0x01 = readygo
    dw engine_state_enter_readygo
    ;; 0x02 = piece active
    dw engine_state_enter_pieceactive
    ;; 0x03 = are
    dw engine_state_enter_are
    ;; 0x04 = lcd
    dw engine_state_enter_lcd
    ;; 0x05 = lineare
    dw engine_state_enter_lineare

engine_state_enter_pregame:
engine_state_enter_readygo:
engine_state_enter_are:
engine_state_enter_lcd:
    mov ax, 0xcafe
    call dbg_ax_hex
    ret

engine_state_enter_lineare:
    call engine_clear_lines
    mov byte [EngineState.next_state], PLAYSTATE_PIECEACTIVE
    call engine_get_lineare
    mov word [EngineState.transition_timer], ax
    ret

engine_state_enter_pieceactive:
    mov ax, 0xcaff
    call dbg_ax_hex
    call engine_next_piece
    ret

engine_handle_rotation:
    mov cx, word [gameinput.pressed]
    mov ax, cx
    and ax, gameinput.mask.a | gameinput.mask.c
    jnz .rot_ccw
    mov ax, cx
    and ax, gameinput.mask.b
    jnz .rot_cw

    ret                         ; no rotation

.rot_ccw:
    mov dx, -1
    jmp .try_rotate

.rot_cw:
    mov dx, 1

.try_rotate:
    push word [EngineState.active_piece_x]
    push word [EngineState.active_piece_rotstate]

    ;; change rotstate. see if it's just fine
    add byte [EngineState.active_piece_rotstate], dl
    and byte [EngineState.active_piece_rotstate], 0x3
    call engine_piece_collides_stack
    or ax, ax
    jz .ok
    cmp ax, 2                   ; check center column rule
    je .fail

    ;; it was not fine. try applying kicks (if we can)
    ;; I and O do not kick but O doesn't need to be checked because it will never change its shape
    ;; I is blockdef #0
    cmp byte [EngineState.active_piece], 0
    je .fail

    ;; apply right kick
    inc byte [EngineState.active_piece_x]
    call engine_piece_collides_stack
    or ax, ax
    jz .ok

    ;; apply left kick
    sub byte [EngineState.active_piece_x], 2 ; -2 bcs we added one with the right kick
    call engine_piece_collides_stack
    or ax, ax
    jz .ok

.fail:
    pop ax
    mov byte [EngineState.active_piece_rotstate], al
    pop ax
    mov byte [EngineState.active_piece_x], al
    ret

.ok:
    mov byte [EngineState.transient.active_piece_updated], 1
    pop ax
    pop ax
    ret


engine_apply_gravity:
    push bx
    push cx
    mov bx, word [EngineState.active_piece_y_frac]
    mov cl, bh
    xor ch, ch
    call engine_get_gravity
    add bx, ax
    sub cl, bh
    neg cl                  ; this results in the actual amount of downwards unit steps the piece is taking

    jcxz .postloop
.check_collision_loop:
    inc byte [EngineState.active_piece_y]
    call engine_piece_collides_stack
    or ax, ax
    jnz .collided

    mov byte [EngineState.transient.active_piece_updated], 1
    mov byte [EngineState.active_piece_lockdelay], 0

    loop .check_collision_loop
.postloop:
    ;; if we got here, there was no collision at all
    ;; this means we can preserve the fractional part of the y coordinate
    mov byte [EngineState.active_piece_y_frac], bl
    jmp .end

.collided:
    ;; collided, we need to move the y coordinate back up and reset the fractional part
    ;; TODO: what happens if active piece y was 0?
    dec byte [EngineState.active_piece_y]
    mov byte [EngineState.active_piece_y_frac], 0

.end:
    pop cx
    pop bx
    ret

engine_get_gravity:
    mov ax, word [gameinput.socd_direction]
    and ax, gameinput.mask.down
    shl ax, 6                   ; down is bit 2 so if pressed it will go to bit 8
    add ax, 0x08
    ret

engine_handle_movement:
    push bx
    push cx
    push dx
    ;; save previous state of this thing so 1 doesn't get overwritten to 0
    mov dl, byte [EngineState.transient.active_piece_updated]
    call engine_get_das
    mov bx, ax
    mov al, byte [EngineState.das_charge]
    cmp al, 1
    je .right
    cmp al, -1
    je .left
    cmp al, bl
    jge .right
    neg bl
    cmp al, bl
    jle .left
    jmp .nocollide

.left:
    mov cl, -1
    jmp .move

.right:
    mov cl, 1

.move:
    mov byte [EngineState.transient.active_piece_updated], 1
    add byte [EngineState.active_piece_x], cl
    call engine_piece_collides_stack
    or ax, ax
    jz .nocollide
    ;; collided, undo movement
    sub byte [EngineState.active_piece_x], cl
    mov byte [EngineState.transient.active_piece_updated], dl

.nocollide:
    pop dx
    pop cx
    pop bx
    ret

engine_get_das:
    mov ax, 6
    ret

engine_update_grounded:
    inc byte [EngineState.active_piece_y]
    call engine_piece_collides_stack
    dec byte [EngineState.active_piece_y]
    or ax, ax
    jz .notgrounded
    ;; grounded here
    inc byte [EngineState.active_piece_lockdelay]
    call engine_get_lockdelay
    cmp byte [EngineState.active_piece_lockdelay], al
    jbe .notgrounded
    ;; this is getting weirdly close to "should be refactored out into its own function" status
    call engine_lock_piece
    call engine_check_full_lines
    cmp byte [EngineState.transient.full_lines], 0xff ; if first is set there's a line clear
    je .no_line_clear
    ;; line cleared here
    mov byte [EngineState.state], PLAYSTATE_LCD
    mov byte [EngineState.next_state], PLAYSTATE_LINEARE
    xchg bx, bx
    call engine_get_lcd
    mov word [EngineState.transition_timer], ax
    ; call engine_clear_lines
    ; call engine_next_piece
    ret


.no_line_clear:
    mov byte [EngineState.state], PLAYSTATE_ARE
    mov byte [EngineState.next_state], PLAYSTATE_PIECEACTIVE
    call engine_get_are
    mov word [EngineState.transition_timer], ax
    call engine_state_enter_are
    ret

.notgrounded:
    ret

engine_lock_piece:
    push si
    push di
    push bx
    push cx
    push dx

    call active_block_to_block_kind
    mov cx, ax
    call get_active_piece_blockdef
    mov si, ax
    ;; si = source piece offsets
    mov bx, 8
.fill_loop:
    sub bx, 2
    mov ax, word [si+bx]
    ;; al = dx ah = dy
    add al, byte [EngineState.active_piece_x]
    add ah, byte [EngineState.active_piece_y]
    xor dx, dx
    add dl, ah
    shl dx, 4
    add dl, al                  ; al is at most 10 so this is not overflowing dl
    mov di, dx
    mov ax, dx
    mov byte [EngineState.board + di], cl
    mov byte [EngineState.update + di], 1
    cmp bx, 0
    jne .fill_loop

    pop dx
    pop cx
    pop bx
    pop di
    pop si
    ret

engine_next_piece:
    call randomizer_next
    mov byte [EngineState.active_piece], al
    mov byte [EngineState.active_piece_rotstate], 0
    mov byte [EngineState.active_piece_x], 3
    mov byte [EngineState.active_piece_y], 0 ; TODO: redo this when we get 21 rows
    mov byte [EngineState.transient.active_piece_updated], 1
    mov byte [EngineState.active_piece_lockdelay], 0
    ;; level shenanigans that we don't need
    ret

engine_get_lockdelay:
    mov ax, 30
    ret

engine_get_are:
    mov ax, 15
    ret

engine_get_lcd:
    mov ax, 30
    ret

engine_get_lineare:
    mov ax, 20
    ret

engine_piece_collides_stack:
    push bp
    mov bp, sp
    push si
    push di
    push bx
    push cx
    push dx

    call get_active_piece_blockdef
    mov si, ax
    ;; si = source piece offsets
    mov cx, 4
.check_loop:
    dec cx
    mov bx, cx
    shl bx, 1
    mov ax, word [si+bx]
    ;; al = dx ah = dy
    add al, byte [EngineState.active_piece_x]
    add ah, byte [EngineState.active_piece_y]
    ;; move offset into board into bx
    cmp al, BOARD_WIDTH
    jae .oob                     ; this will conveniently also jump on negative numbers
    cmp ah, BOARD_HEIGHT
    jae .oob
    mov bx, 0
    mov bl, ah
    shl bx, 4
    xor dx, dx
    mov dl, al
    add bx, dx
    cmp byte [EngineState.board + bx], 0
    jne .collision
    or cx, cx
    jnz .check_loop
    ;; no collision!
    xor ax, ax
    jmp .end

.collision:
    ;; check center column rule
    sub al, [EngineState.active_piece_x]
    cmp al, 1
    je .center_column
    mov ax, 1
    jmp .end

.oob:
    mov ax, 4
    jmp .end

.center_column:
    mov ax, 2

.end:
    pop dx
    pop cx
    pop bx
    pop di
    pop si
    pop bp
    ret

;;; si = y coord
;;; returns in ax
engine_is_line_full:
    push bx
    push si
    mov ax, 0
    mov bx, BOARD_WIDTH
    shl si, 4
.loop:
    cmp byte [EngineState.board - 1 + si + bx], 0; -1 because bx is "1-indexed" in this loop
    je .end
    dec bx
    jnz .loop

    mov ax, 1                   ; we only get here if we never jump to end and fall through the jnz

.end:
    pop si
    pop bx
    ret

;;; NOTE: this function depends on a sane board state in order to not buffer overflow. there need to be at most 4 full lines
;;; which is guaranteed under normal gameplay except in the presence of items, which i am not implementing for now
engine_check_full_lines:
    push si
    push di
    mov word [EngineState.transient.full_lines], 0xffff
    mov word [EngineState.transient.full_lines + 2], 0xffff
    mov si, BOARD_HEIGHT
    mov di, EngineState.transient.full_lines
.check_loop:
    dec si
    call engine_is_line_full
    or ax, ax
    jz .notfull
    mov ax, si
    mov byte [di], al           ; not using stosb here because i do not feel like setting ES
    inc di
.notfull:
    or si, si
    jnz .check_loop

    pop di
    pop si
    ret

;;; si = line to clear
;;; this does not move the rest of the board down!
engine_clear_line:
    push si
    push di
    push es
    mov ax, ds
    mov es, ax
    cld

    ;; zero out the target line with rep stosb
    shl si, 4
    mov di, EngineState.board
    mov cx, BOARD_WIDTH
    mov al, 0
    rep stosb

    pop es
    pop di
    pop si
    ret

;;; si = first "destination" line - that is, the line that the first moved line will end up at
;;; this is so that it can be straightforwardly used after a line is cleared without changing the argument
engine_move_lines_down:
    ;; check if si is 0, if yes there is nothing to do
    cmp si, 0
    jne .things_to_do
    ret
.things_to_do:
    push es
    push si
    push di
    push si                     ; for convenience
    mov ax, ds
    mov es, ax

    ;; the way we accomplish the moving is with a rep movsb with the direction flag set, essentially a memmove()
    std
    shl si, 4
    ;; we want to move as many bytes as there are left to the start of the board, which is conveniently in si right now
    mov cx, si
    ;; we want the destination pointer at the end of the si-pointed line (base+si+BOARD_WIDTH_INTERNAL-1),
    ;; and source at the end of the previous line (base+si-1)
    add si, EngineState.board - 1
    mov di, si
    add di, BOARD_WIDTH_INTERNAL
    ;; magic!
    rep movsb

    ;; we also need to let the draw code know that it needs to update the entire board up to that point
    pop si                      ; retrieve the si we pushed earlier
    ;; mostly the same as before with stosb instead
    mov al, 1
    shl si, 4
    mov cx, si
    add si, EngineState.update - 1
    mov di, si
    add di, BOARD_WIDTH_INTERNAL
    ;; magic!
    rep stosb

    cld
    pop di
    pop si
    pop es
    ret

engine_clear_lines:
    push bx
    mov bx, 4
    xor ah, ah
.lp:
    dec bx
    mov al, byte [EngineState.transient.full_lines + bx]
    cmp al, -1
    je .no_line

    mov si, ax
    call engine_clear_line
    call engine_move_lines_down

.no_line:
    or bx, bx
    jnz .lp

    pop bx
    ret




active_block_to_block_kind:
    mov ax, BLOCKKIND_WHITE
    ret

get_active_piece_blockdef:
    mov al, byte [EngineState.active_piece]
    xor ah, ah
    ;; blockdef offset = (active_piece_idx * 4 + active_piece_rotstate) * sizeof(blockdef)
    ;; sizeof(blockdef) = 8
    shl ax, 2
    add al, byte [EngineState.active_piece_rotstate] ; this will never cause al to overflow because there's only 7 pieces
    shl ax, 3
    add ax, BlockShapes
    ret

get_pre_rotation_blockdef:
    mov al, byte [EngineState.active_piece]
    xor ah, ah
    ;; blockdef offset = (active_piece_idx * 4 + active_piece_rotstate) * sizeof(blockdef)
    ;; sizeof(blockdef) = 8
    shl ax, 2
    add al, byte [EngineState.transient.prev_rotstate] ; this will never cause al to overflow because there's only 7 pieces
    shl ax, 3
    add ax, BlockShapes
    ret
