;;; constants for engine.asm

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

EngineState.scoring.score equ 0xef00 ; dword
EngineState.scoring.level100 equ EngineState.scoring.score + 4 ; byte
EngineState.scoring.level equ EngineState.scoring.level100 + 1 ; byte
EngineState.scoring.lines equ EngineState.scoring.level + 1    ; word
