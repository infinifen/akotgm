SCREEN_WIDTH equ 320
SCREEN_HEIGHT equ 200

BLOCKKIND_CLEAR equ 0
BLOCKKIND_WHITE equ 1

LAYOUT_GAMEBOARD_OFFSET_X equ 130
LAYOUT_GAMEBOARD_OFFSET_Y equ 37

BOARD_HEIGHT equ 21
BOARD_WIDTH equ 10
MINO_SIZE equ 6

BOARD_WIDTH_INTERNAL equ 16

%include 'blockdef.asm'

GlobalGameState:
.board:
    times BOARD_HEIGHT*BOARD_WIDTH_INTERNAL db 0
.update:
    times BOARD_HEIGHT*BOARD_WIDTH_INTERNAL db 1
.state:
    db 0
.active_piece:
    db 0
.active_piece_rotstate:
    db 0
