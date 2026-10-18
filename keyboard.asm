;;; keyboard irq handler vars are held at 0x1000:0xF000

keyboard_irq_keycode equ 0xf000
;; bit 0 = release bit 1 = extended
keyboard_irq_extended_release equ 0xf001
keyboard_irq_ignorectr equ 0xf002
keyboard_irq_onkeyevent equ 0xf003

;;; my "keycodes" are words of the format 000000er kkkkkkkk
;;; e = extended, r = release, k = scancode

keyboard_irq_handler:
    push ax
    push bx
    push ds
    ;; despite using cs: everywhere we want to save ds and force it to 0x1000 here because we will be calling into the "main game code"
    mov ax, 0x1000
    mov ds, ax
    mov byte [cs:keyboard_irq_keycode], 0
    xor ah, ah
    in al, 0x60
    ;call dbg_ax_hex
    cmp byte [cs:keyboard_irq_ignorectr], 0
    jnz .ignore_data
    ;; compare to "special" values
    cmp al, 0xe0                ; extended
    je .extended
    cmp al, 0xf0                ; release
    je .release
    cmp al, 0xe1                ; dreaded pause key
    je .pause
    ;call dbg_ax_hex
; this is a "normal" keycode
    mov byte [cs:keyboard_irq_keycode], al
    ; call game handler here
    call [keyboard_irq_onkeyevent]
    mov byte [cs:keyboard_irq_extended_release], 0
    jmp .end

.extended:
    mov ax, 0xe000
    or byte [cs:keyboard_irq_extended_release], 0x02
    jmp .end

.release:
    mov ax, 0xf000
    or byte [cs:keyboard_irq_extended_release], 0x01
    jmp .end

.pause:
    mov byte [cs:keyboard_irq_ignorectr], 8 ; falls through to .ignore_data, so we're including the byte we just received

.ignore_data:
    dec byte [cs:keyboard_irq_ignorectr]

.end:
    mov al, 0x20
    out 0x20, al
    pop ds
    pop bx
    pop ax
    iret


PS2Init:
    ;; disable ps/2 devices
    mov al, 0xad
    out 0x64, al
    call .waitforacceptdata
    mov al, 0xa7
    out 0x64, al
    call .waitforacceptdata
    in al, 0x64
    and al, 0x01
    jz .noread
    in al, 0x60                 ; discard just in case
.noread:
    ;; write configuration byte
    mov al, 0x60
    out 0x64, al
    call .waitforacceptdata

    mov al, 0b0_01_10_1_00      ; second port disabled, translation disabled, first port also disabled rn
                                ; without irqs for now!! we want to poll for a bit, will reenable later
    out 0x60, al
    call .waitforacceptdata
    ;; todo add the test commands and stuff here

    ;; reenable first port
    mov al, 0xae
    out 0x64, al

    call .waitforacceptdata
    mov al, 0xf5
    out 0x60, al                ; disable scanning

    ;; wait for ack from keyboard, ignoring anything else
    call .waitforack
    ;; set scan code set 2
    mov al, 0xf0
    out 0x60, al
    call .waitforacceptdata

    mov al, 0x02
    out 0x60, al
    call .waitforack

    ;; enable scanning
    mov al, 0xf4
    out 0x60, al
    call .waitforack

    mov al, 0x60
    out 0x64, al
    call .waitforacceptdata

    ;; reenable irqs
    mov al, 0b0_00_00_1_01      ; second port disabled, translation disabled, first port enabled
                                ; with irqs this time
    out 0x60, al
    ret

.waitforack:
    in al, 0x64
    and al, 0x01
    jz .waitforack
    in al, 0x60
    cmp al, 0xfa
    jne .waitforack
    ret

.waitforacceptdata:
    in al, 0x64
    and al, 0x02
    jnz .waitforacceptdata
    ret
