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

.no_piece_movement:
    call engine_update_grounded
    ret

.state_transition:
    mov al, byte [EngineState.next_state]
    mov byte [EngineState.state], al
    ;; call on_state_transition
    jmp .after_state_transition

engine_on_state_transition:
    ;; TODO: implement..
    ret

engine_handle_rotation:
    ;; TODO: complicated!! let's do it later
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
    mov ax, 0x20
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
    or ax, ax
    jz .notgrounded
    ;; grounded here
    inc byte [EngineState.active_piece_lockdelay]
    call engine_get_lockdelay
    cmp byte [EngineState.active_piece_lockdelay], al
    jbe .notgrounded
    dec byte [EngineState.active_piece_y]
    call engine_lock_piece
    call engine_next_piece
    ret

.notgrounded:
    dec byte [EngineState.active_piece_y]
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
    call dbg_ax_hex
    ;; al = dx ah = dy
    add al, byte [EngineState.active_piece_x]
    add ah, byte [EngineState.active_piece_y]
    call dbg_ax_hex
    xor dx, dx
    add dl, ah
    shl dx, 4
    add dl, al                  ; al is at most 10 so this is not overflowing dl
    mov di, dx
    mov ax, dx
    call dbg_ax_hex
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
    ;; TODO: make this actually do things
    mov byte [EngineState.active_piece], 3
    mov byte [EngineState.active_piece_rotstate], 1
    mov byte [EngineState.active_piece_x], 3
    mov byte [EngineState.active_piece_y], 0 ; TODO: redo this when we get 21 rows
    mov byte [EngineState.transient.active_piece_updated], 1
    mov byte [EngineState.active_piece_lockdelay], 0
    ;; level shenanigans that we don't need

engine_get_lockdelay:
    mov ax, 30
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
    inc si
    cmp byte [EngineState.board - 1 + si + bx], 0; -1 because bx is "1-indexed" in this loop
    je .end
    dec bx
    jnz .loop

    mov ax, 1                   ; we only get here if we never jump to end and fall through the jnz

.end:
    pop si
    pop bx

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
