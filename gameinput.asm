;;; game input is held at 0x1000:0xf100
gameinput.inputstate equ 0xf100
gameinput.mask.left equ 1 << 0
gameinput.mask.right equ 1 << 1
gameinput.mask.down equ 1 << 2
gameinput.mask.a equ 1 << 3
gameinput.mask.b equ 1 << 4
gameinput.mask.c equ 1 << 5
gameinput.mask.start equ 1 << 6

gameinput.latch equ 0xf180
gameinput.last equ 0xf182
gameinput.held equ 0xf184
gameinput.pressed equ 0xf186

gameinput.socd_direction equ 0xf188
gameinput.socd_last equ 0xf189

keybinds equ 0xf102
keybinds.left equ 0xf102
keybinds.right equ 0xf104
keybinds.down equ 0xf106
keybinds.a equ 0xf108
keybinds.b equ 0xf10a
keybinds.c equ 0xf10c
keybinds.start equ 0xf10e
keybinds.count equ (keybinds.start - keybinds) / 2 + 1


;; todo: customizable keybinds
init_gameinput:
    mov word [gameinput.inputstate], 0
    mov word [keybinds.left],  0x026b  ; left arrow
    mov word [keybinds.right], 0x0274  ; right arrow
    mov word [keybinds.down],  0x0272  ; down arrow
    mov word [keybinds.a],     0x001a  ; Z key
    mov word [keybinds.b],     0x0022  ; X key
    mov word [keybinds.c],     0x0021  ; C key
    mov word [keybinds.start], 0x005a  ; return key

    mov word [keyboard_irq_onkeyevent], GameInputCallback
    ret

;; this is executed in an interrupt context
GameInputCallback:
    push ax
    push bx
    push cx
    push dx

    mov ax, word [keyboard_irq_keycode]
    mov dx, ax
    and ax, 0x2ff               ; ignore release bit, ax is now the keycode
    and dx, 0x100               ; dx = 0x100 -> dh = 1 if release
    xor dh, 0x01                ; dh = 1 if press
    shr dx, 8                   ; dl = 1 if press
    mov cx, keybinds.count
.keycheck_loop:
    dec cx
    mov bx, cx
    shl bx, 1
    cmp ax, word [keybinds + bx]
    jne .key_no_match
    ;; key matches here
    mov bx, 1
    shl bx, cl
    shl dx, cl                  ; gets the 1 in the right place
    not bx
    and word [gameinput.inputstate], bx ; zero out the bit corresponding to the input key
    or word [gameinput.inputstate], dx ; set it to the corresponding dx bit
.key_no_match:
    or cx, cx
    jnz .keycheck_loop

    pop dx
    pop cx
    pop ax
    pop bx
    ret

gameinput_cycle:
    push ax
    push bx
    mov ax, word [gameinput.inputstate]
    mov bx, word [gameinput.latch]
    mov word [gameinput.last], bx
    mov word [gameinput.latch], ax
    and bx, ax                  ; if pressed now and last frame -> held
    mov word [gameinput.held], bx
    not bx                      ; not held -> not pressed last frame
    and ax, bx                  ; and pressed now -> just pressed
    mov word [gameinput.pressed], ax
    call gameinput_socd_clean
    pop bx
    pop ax
    ret

gameinput_socd_clean:
    ;; check if there's any applicable input at all
    mov ax, word [gameinput.latch]
    and ax, gameinput.mask.down | gameinput.mask.left | gameinput.mask.right
    call dbg_ax_hex
    jz .noinput
    ;; check for both left/right
    and ax, gameinput.mask.left | gameinput.mask.right
    cmp ax, gameinput.mask.left | gameinput.mask.right
    je .lr_both
    ;; only one of left/right pressed rn
    mov byte [gameinput.socd_last], al
    mov byte [gameinput.socd_direction], al
    jmp .down_check


.lr_both:
    mov ax, word [gameinput.pressed]
    and ax, gameinput.mask.left | gameinput.mask.right
    cmp ax, gameinput.mask.left | gameinput.mask.right
    je .both_pressed_now
    ;; check if one of em is pressed
    or ax, ax
    jnz .oneofthem              ; something is pressed and it's not both, therefore it's one
    mov al, byte [gameinput.socd_last]
    mov byte [gameinput.socd_direction], al
    jmp .down_check

.oneofthem:
    mov byte [gameinput.socd_last], al
    mov byte [gameinput.socd_direction], al
    jmp .down_check


.both_pressed_now:
    ;; right wins, i guess
    mov byte [gameinput.socd_last], gameinput.mask.right
    mov byte [gameinput.socd_direction], gameinput.mask.right

.down_check:
    mov ax, word [gameinput.latch]
    and ax, gameinput.mask.down
    jz .end
    mov byte [gameinput.socd_direction], gameinput.mask.down
    jmp .end

.noinput:
    mov word [gameinput.socd_direction], 0 ; this also clears out socd_last

.end:
    ret
