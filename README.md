# Runner (динозаврик) на собственном SoC — курсовая, вариант 10, оценка «5»

## Запуск (3 команды)
```bash
# 0) для окна: pip install pygame
# 1) один раз: Icarus Verilog (+ GTKWave для диаграмм)
#    Ubuntu/Debian: sudo apt install iverilog gtkwave   macOS: brew install icarus-verilog gtkwave
#    Windows: установщик Icarus Verilog (bleyer.org/icarus), галочка "Add to PATH"; Python 3.x
make test      # ассемблирование + автотесты (ISA-тест и «бот» играет 1500 кадров)
make gui       # ИГРАТЬ В ОКНЕ (pygame): ПРОБЕЛ / W / ↑ — прыжок, Esc — выход
make run       # то же в терминале (ASCII), без pygame
make demo      # окно, играет бот (для проверки)
make wave      # временные диаграммы: gtkwave build/isa.vcd
```
Без `make` (Windows):
```
python tools/asm.py sw/runner.asm -o sw/runner.hex --bin --lst
iverilog -g2005 -o build/runner.vvp tb/tb_runner.v rtl/*.v
python tools/play.py
```
Параметр `--hz 3000` ускоряет темп игры, `--hz 1500` замедляет.

## Архитектура
* 8-битные данные, 16-битная инструкция, 8 регистров R0..R7 (R0 ≡ 0), ROM 256 слов, RAM 128 байт, однотактный (single-cycle) процессор.
* Сброс синхронный. Флагов нет: ветвления сравнивают два регистра (BEQ/BNE).

### Формат команд
| Тип | [15:12] | [11:9] | [8:6] | [5:3] | [2:0] |
|---|---|---|---|---|---|
| R  | op | rd | rs | rt | – |
| I8 | op | rd | imm8 [7:0] |||
| M/B| op | ra | rb | off6 [5:0] (знаковое) ||
| J  | op | addr [7:0] (в 12-битном поле) ||||

### Система команд
| Код | Мнемоника | Действие |
|---|---|---|
| 0 | NOP | — |
| 1–5 | ADD/SUB/AND/OR/XOR rd,rs,rt | rd = rs ∘ rt |
| 6 | NOT rd,rs | rd = ~rs |
| 7 | LDI rd,imm8 | rd = imm8 |
| 8 | ADDI rd,imm8 | rd += imm8 |
| 9 | LD rd,rs,off | rd = MEM[rs+off] |
| A | ST rd,rs,off | MEM[rs+off] = rd |
| B | JMP addr | PC = addr |
| C / D | BEQ / BNE ra,rb,label | если ra==rb / ra!=rb: PC = PC+1+off6 |
| **E** | **SPEED rd,rs** | **кастомная (SPEED_ACCEL)**: rd = max(60, 200 − 4·rs) за 1 такт |
| F | SHL/SHR rd,rs (func 0/1), HALT (func 7) | сдвиг на 1 / останов |

Псевдокоманды ассемблера: `MOV`, `CLR`, `INC`, `DEC`, директива `.equ`.

### Карта адресов данных
| Адрес | Назначение |
|---|---|
| 0x00–0x7F | RAM (RAM[0] — состояние LFSR) |
| 0x80–0x8F | VIDEO: 16 ячеек LED-строки (0 пусто, 1 кактус, 2 дино, 3 дино в прыжке, 5 проигрыш) |
| 0x90 | SCORE |
| 0x91 | KEY (бит0 = прыжок; чтение сбрасывает защёлку) |
| 0x92 | GAME_OVER |
| 0x93 | FRAME_SYNC (запись = «кадр готов») |

## Иерархия модулей
`soc_top` → `cpu_core` (`control_unit`, `register_file`, `alu`, `program_counter`) + `memory_top` (ROM, RAM, `mmio`).

## Как устроен мост
`tb_runner.v` на каждую запись в FRAME_SYNC печатает кадр в stdout и **блокируется** на `$fgetc(stdin)`.
`tools/play.py` запускает `vvp` как подпроцесс, неблокирующе читает клавиатуру, ждёт время кадра
(такты за кадр / `--hz`), рисует экран ANSI-графикой и отвечает `J` или `.`.
Так как задержку кадра считает инструкция `SPEED`, игра реально ускоряется с очками.

## Графическое окно (play_gui.py)
Окно рисует то, что процессор записал в видеопамять 1x16: ячейка с кактусом -> спрайт кактуса,
ячейка 3 -> динозавр в прыжке. Между кадрами положение интерполируется (плавный бег, прыжок по параболе).
Логика игры (столкновения, счёт, скорость) — только на процессоре.

## Что проверено
* `tb_isa.v`: сумма 1..10, логика, сдвиги, LD/ST, SPEED (200/160/60) — PASS.
* `+BOT`: бот играет 1500 кадров, счёт 78, смертей 0 — PASS.
