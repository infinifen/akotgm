;; Block definitions are stored as four pairs of byte-sized x/y offsets.

BlockShapes:
.I_0:
    db 0, 1
    db 1, 1
    db 2, 1
    db 3, 1
.I_R:
    db 2, 0
    db 2, 1
    db 2, 2
    db 2, 3
.I_180:
    db 0, 1
    db 1, 1
    db 2, 1
    db 3, 1
.I_L:
    db 2, 0
    db 2, 1
    db 2, 2
    db 2, 3

.T_0:
    db 0, 1
    db 1, 1
    db 2, 1
    db 1, 2
.T_R:
    db 0, 1
    db 1, 0
    db 1, 1
    db 1, 2
.T_180:
    db 0, 2
    db 1, 1
    db 1, 2
    db 2, 2
.T_L:
    db 1, 0
    db 1, 1
    db 1, 2
    db 2, 1

.L_0:
    db 0, 1
    db 0, 2
    db 1, 1
    db 2, 1
.L_R:
    db 0, 0
    db 1, 0
    db 1, 1
    db 1, 2
.L_180:
    db 0, 2
    db 1, 2
    db 2, 1
    db 2, 2
.L_L:
    db 1, 0
    db 1, 1
    db 1, 2
    db 2, 2

.J_0:
    db 0, 1
    db 1, 1
    db 2, 1
    db 2, 2
.J_R:
    db 0, 2
    db 1, 0
    db 1, 1
    db 1, 2
.J_180:
    db 0, 1
    db 0, 2
    db 1, 2
    db 2, 2
.J_L:
    db 1, 0
    db 1, 1
    db 1, 2
    db 2, 0

.S_0:
    db 0, 2
    db 1, 1
    db 1, 2
    db 2, 1
.S_R:
    db 0, 0
    db 0, 1
    db 1, 1
    db 1, 2
.S_180:
    db 0, 2
    db 1, 1
    db 1, 2
    db 2, 1
.S_L:
    db 0, 0
    db 0, 1
    db 1, 1
    db 1, 2

.Z_0:
    db 0, 1
    db 1, 1
    db 1, 2
    db 2, 2
.Z_R:
    db 1, 1
    db 1, 2
    db 2, 0
    db 2, 1
.Z_180:
    db 0, 1
    db 1, 1
    db 1, 2
    db 2, 2
.Z_L:
    db 1, 1
    db 1, 2
    db 2, 0
    db 2, 1

.O_0:
    db 1, 1
    db 1, 2
    db 2, 1
    db 2, 2
.O_R:
    db 1, 1
    db 1, 2
    db 2, 1
    db 2, 2
.O_180:
    db 1, 1
    db 1, 2
    db 2, 1
    db 2, 2
.O_L:
    db 1, 1
    db 1, 2
    db 2, 1
    db 2, 2

;; ITLJSZO
Blocks:
    dw BlockShapes.I_0
    dw BlockShapes.T_0
    dw BlockShapes.L_0
    dw BlockShapes.J_0
    dw BlockShapes.S_0
    dw BlockShapes.Z_0
    dw BlockShapes.O_0

NumberOfBlocks equ 7
