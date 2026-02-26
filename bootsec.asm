org 0x7c00

start:
boot_enforcecsip:
    jmp 0x0:realstart
realstart:
    mov ax, 0
    mov ds, ax
    mov ax, 0xb800
    mov es, ax
    mov byte [es:0x0], 'a'
    mov byte [es:0x1], 0b00001111
    mov byte [es:0x2], 'z'
    mov byte [es:0x3], 0b00001111
    mov byte [es:0x4], 'q'
    mov byte [es:0x5], 0b00001111
;;     mov ah, 0
;;     mov al, 13h
;;     int 10h

;;     mov ax, 0xa000
;;     mov es, ax
;;     mov cx, 15
;; .colorswap:
;;     mov bx, 64000
;; .blit:
;;     mov byte [es:bx], cl
;;     dec bx
;;     jnz .blit
;;     loop .colorswap

.load:
    ;; load rest of game at 0x1000:0, then jump to it
    ;; dl already holds the drive number
    mov ax, 0x1000
    mov es, ax
    mov ah, 0x02
    mov al, 1                   ; read 1 sector for now
    xor bx, bx

    mov ch, 0                   ; cylinder
    mov dh, 0                   ; head
    mov cl, 2                   ; sector after boot sector
    int 13h
    mov ax, 3                   ; reset to basic text mode
    int 10h
    jc .loaderror
    jmp 0x1000:0x0


.loaderror:
    mov ax, 0xB800
    mov es, ax
    mov [es:0x0], 'E'
    mov [es:0x1], 'r'
    mov [es:0x2], 'r'

    jmp $



times 510 - $ + start db 0
dw 0xaa55                       ; boot sector ends here

