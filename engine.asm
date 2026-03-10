EngineState equ 0xe000

EngineState.board equ EngineState
EngineState.update equ EngineState.board + BOARD_HEIGHT*BOARD_WIDTH_INTERNAL
EngineState.state equ EngineState.update + BOARD_HEIGHT*BOARD_WIDTH_INTERNAL
EngineState.transition_timer equ EngineState.state + 1
EngineState.next_state equ EngineState.transition_timer + 1
EngineState.active_piece equ EngineState.next_state + 1
EngineState.active_piece_rotstate equ EngineState.active_piece + 1
EngineState.das equ EngineState.active_piece_rotstate + 1
EngineState.das_charge equ EngineState.das + 1
