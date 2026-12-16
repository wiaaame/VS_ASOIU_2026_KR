; ============================================================================
;  RUNNER (Динозаврик) — вариант 10, оценка 5
;  Вывод : 1x16 LED-строка (MMIO 0x80..0x8F), ввод: кнопка «прыжок» (0x91)
;  Кастомная инструкция: SPEED rd, rs  (SPEED_ACCEL) — rd = задержка кадра по очкам rs
;
;  Регистры:  R0 = 0 (константа)      R1 = 0x80 (база MMIO)
;             R2 = score              R3 = x кактуса (столбец)
;             R4 = счётчик прыжка (0 = на земле)
;             R5, R6, R7 = временные
;  RAM[0]    = состояние LFSR (псевдослучайные интервалы между кактусами)
; ============================================================================

        .equ DINO_X,   2        ; столбец динозавра
        .equ JUMP_LEN, 5        ; сколько кадров длится прыжок
        .equ V_SCORE,  16       ; 0x90 = 0x80 + 16
        .equ V_KEY,    17       ; 0x91
        .equ V_OVER,   18       ; 0x92
        .equ V_SYNC,   19       ; 0x93
        .equ CELL_CACTUS, 1
        .equ CELL_DINO,   2
        .equ CELL_AIR,    3
        .equ CELL_DEAD,   5

; ---------------------------- инициализация --------------------------------
boot:
        LDI  R5, 0xA7           ; seed LFSR (ненулевой), только при включении
        ST   R5, R0, 0
start:
        LDI  R1, 0x80           ; база MMIO
        CLR  R2                 ; score = 0
        LDI  R3, 20             ; первый кактус появится не сразу
        CLR  R4                 ; на земле
        ST   R0, R1, V_SCORE
        ST   R0, R1, V_OVER

; ------------------------------ игровой цикл -------------------------------
frame:
        ; ---- 1. ВВОД ----
        LD   R6, R1, V_KEY      ; чтение сбрасывает защёлку кнопки
        BEQ  R6, R0, move       ; кнопка не нажата
        BNE  R4, R0, move       ; уже в воздухе
        LDI  R4, JUMP_LEN       ; прыжок!

        ; ---- 2. ЛОГИКА ----
move:
        DEC  R3                 ; кактус едет влево
        BNE  R3, R0, collide
        INC  R2                 ; кактус ушёл за край: +1 очко
        ST   R2, R1, V_SCORE
        ; шаг LFSR (Galois, полином x^8+x^4+x^3+x^2+1 -> 0x1D)
        LD   R5, R0, 0
        LDI  R6, 0x80
        AND  R6, R5, R6
        SHL  R5, R5
        BEQ  R6, R0, lfsr_ok
        LDI  R6, 0x1D
        XOR  R5, R5, R6
lfsr_ok:
        ST   R5, R0, 0
        LDI  R6, 7
        AND  R6, R5, R6         ; случайно 0..7
        ADDI R6, 16             ; следующий кактус: x = 16..23
        MOV  R3, R6

collide:
        LDI  R6, DINO_X
        BNE  R3, R6, draw       ; кактус не над динозавром
        BNE  R4, R0, draw       ; динозавр в воздухе — перепрыгнул
        JMP  game_over

        ; ---- 3. ОТРИСОВКА ----
draw:
        LDI  R6, 16             ; очистить 16 ячеек
clear:  ADD  R7, R1, R6
        ST   R0, R7, -1
        DEC  R6
        BNE  R6, R0, clear

        LDI  R6, 0xF0           ; кактус виден, если x < 16
        AND  R6, R3, R6
        BNE  R6, R0, no_cactus
        ADD  R7, R1, R3
        LDI  R6, CELL_CACTUS
        ST   R6, R7, 0
no_cactus:
        LDI  R6, CELL_DINO
        BEQ  R4, R0, put_dino
        LDI  R6, CELL_AIR
put_dino:
        ST   R6, R1, DINO_X
        BEQ  R4, R0, sync
        DEC  R4                 ; прыжок идёт к концу

        ; ---- 4. ЗАДЕРЖКА КАДРА (ускоряется с очками) ----
sync:
        SPEED R5, R2            ; <<< кастомная инструкция
        ST   R0, R1, V_SYNC     ; «кадр готов» -> мост выводит экран
wait:   DEC  R5
        BNE  R5, R0, wait
        JMP  frame

; ------------------------------- проигрыш ----------------------------------
game_over:
        LDI  R6, CELL_DEAD
        ST   R6, R1, DINO_X
        LDI  R6, 1
        ST   R6, R1, V_OVER
over_loop:
        ST   R0, R1, V_SYNC
        LDI  R5, 100
over_wait:
        DEC  R5
        BNE  R5, R0, over_wait
        LD   R6, R1, V_KEY
        BEQ  R6, R0, over_loop  ; ждём нажатия для рестарта
        JMP  start
