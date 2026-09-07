GLOBAL_TICKS dd 0

SCREEN_WIDTH equ 320
SCREEN_HEIGHT equ 200

LAYOUT_GAMEBOARD_OFFSET_X equ 130
LAYOUT_GAMEBOARD_OFFSET_Y equ 37

BOARD_HEIGHT equ 21
BOARD_WIDTH equ 10
MINO_SIZE equ 6

BOARD_WIDTH_INTERNAL equ 16

BLOCKKIND_CLEAR equ 0
BLOCKKIND_RED equ 1
BLOCKKIND_CYAN equ 2
BLOCKKIND_ORANGE equ 3
BLOCKKIND_BLUE equ 4
BLOCKKIND_PINK equ 5
BLOCKKIND_GREEN equ 6
BLOCKKIND_YELLOW equ 7
BLOCKKIND_WHITE equ 8


;;; States that a game can be in.
;;; Bit 7 set indicates that piece movement is possible in this state (and thus, the active piece should be drawn).
;;; Bit 6 set indicates that DAS charging is possible in this state.
PLAYSTATE_PREGAME equ 0x0
PLAYSTATE_READYGO equ 0x41
PLAYSTATE_PIECEACTIVE equ 0xC2
PLAYSTATE_ARE equ 0x43
PLAYSTATE_LCD equ 0x44
PLAYSTATE_LINEARE equ 0x45



%include 'blockdef.asm'
