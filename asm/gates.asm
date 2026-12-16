; ===========================================================================
; Вариант 15 (оценка 4): Logic Gate Emulator
; Читает кнопки A, B и DIP-переключатель (выбор операции), выводит результат
; на LED. Выполняется бесконечно (опрос в реальном времени).
;   DIP = 00 -> AND    01 -> OR    10 -> XOR    11 -> (не определено) LED=0
; ===========================================================================
        .equ  MMIO,   0xF0          ; база MMIO
        .equ  BTN_A,  0             ; смещения регистров
        .equ  BTN_B,  1
        .equ  DIP,    2
        .equ  LED,    3

        LDI   R7, MMIO              ; R7 = база MMIO
        LDI   R6, 3                 ; маска DIP
        LDI   R5, 1                 ; константа 1

loop:   LOAD  R1, [R7+BTN_A]        ; R1 = A
        LOAD  R2, [R7+BTN_B]        ; R2 = B
        LOAD  R3, [R7+DIP]          ; R3 = код операции
        AND   R3, R3, R6
        BEQ   R3, R0, op_and        ; 00
        BEQ   R3, R5, op_or         ; 01
        LDI   R4, 2
        BEQ   R3, R4, op_xor        ; 10
        CLR   R4                    ; 11 - неопределено -> 0
        JMP   out
op_and: AND   R4, R1, R2
        JMP   out
op_or:  OR    R4, R1, R2
        JMP   out
op_xor: XOR   R4, R1, R2
out:    STORE R4, [R7+LED]          ; вывод на светодиод
        JMP   loop
