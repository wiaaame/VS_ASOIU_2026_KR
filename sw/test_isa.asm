; Самотест ISA: сумма 1..10, SPEED_ACCEL, SHL/SHR, LD/ST, ветвления
        LDI  R1, 10          ; счётчик
        CLR  R2              ; сумма
loop:   ADD  R2, R2, R1
        DEC  R1
        BNE  R1, R0, loop
        ST   R2, R0, 1       ; mem[1] = 55

        CLR  R3
        SPEED R4, R3         ; score=0  -> 200
        ST   R4, R0, 2
        LDI  R3, 10
        SPEED R4, R3         ; score=10 -> 160
        ST   R4, R0, 3
        LDI  R3, 40
        SPEED R4, R3         ; score=40 -> 60 (насыщение)
        ST   R4, R0, 4

        LDI  R5, 0x41
        SHL  R6, R5          ; 0x82
        ST   R6, R0, 5
        SHR  R7, R6          ; 0x41
        ST   R7, R0, 6

        LDI  R1, 0x0F
        LDI  R2, 0xF0
        OR   R3, R1, R2      ; 0xFF
        XOR  R4, R3, R1      ; 0xF0
        NOT  R5, R4          ; 0x0F
        SUB  R6, R3, R5      ; 0xF0
        ST   R3, R0, 7
        ST   R4, R0, 8
        ST   R5, R0, 9
        ST   R6, R0, 10
        LD   R7, R0, 1       ; чтение обратно = 55
        ST   R7, R0, 11
        HALT
