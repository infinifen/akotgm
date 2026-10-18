org 0x7c00

start:
boot_enforcecsip:
    jmp 0x0:realstart
realstart:
    mov ax, 0
    mov ds, ax

.load:
    ;; load rest of game at 0x1000:0, then jump to it
    ;; dl already holds the drive number
    mov ax, 0x1000
    mov es, ax
    mov ah, 0x02
    mov al, 6                   ; read 6 sectors for now
    xor bx, bx

    mov ch, 0                   ; cylinder
    mov dh, 0                   ; head
    mov cl, 2                   ; sector after boot sector
    int 13h
    jc .loaderror
    mov ax, 3                   ; reset to basic text mode
    int 10h
    ;; load gfx
    mov ax, 0x2000
    mov es, ax
    mov ah, 0x02
    mov al, 1                   ; 1 sector for now
    xor bx, bx
    mov ch, 0
    mov dh, 0
    mov cl, 16                  ; whatever go my sector 16
    int 13h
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

