# Курсовая, оценка 3 — вариант 8: НОК (машинный код)

Процессор 8 бит / команда 16 бит, ROM + RAM, программа НОК **в машинных кодах** (`prog/lcm_machine.mem`),
данные загружаются в RAM через `$readmemb` (`prog/lcm_ram.mem`), ответ — в `RAM[0x02]`, флаг ошибки (НОК>255) — в `RAM[0x03]`.

## Запуск в VS Code
1. Установите: **Icarus Verilog** (Windows: https://bleyer.org/icarus/ — при установке отметить «Add to PATH»; Ubuntu: `sudo apt install iverilog gtkwave`; macOS: `brew install icarus-verilog gtkwave`), **GTKWave** (на Windows идёт вместе с Icarus-сборкой bleyer.org), **Python 3**.
2. VS Code → *File → Open Folder…* → выберите папку `kr3_lcm`. Согласитесь поставить рекомендованные расширения (Verilog-HDL, Python).
3. Перезапустите VS Code (чтобы подхватился PATH). Проверка: *Terminal → New Terminal* → `iverilog -V`.
4. *Terminal → Run Task…* → **«Тест НОК (вариант 8)»** (или `Ctrl+Shift+B`). В терминале появятся строки PASS и итог `ВСЕ ТЕСТЫ ПРОЙДЕНЫ: 12/12`.
5. Временные диаграммы: *Run Task…* → **«Временные диаграммы (GTKWave)»**. В GTKWave слева выберите `tb_lcm → dut`, добавьте сигналы (`clk`, `halted`, `u_cpu.u_pc.pc`, `u_cpu.ir`, `u_cpu.u_rf` → r1…r7, `u_mem.u_ram` → m0…m3) двойным кликом и нажмите «Zoom Fit».
   Либо откройте `build/lcm.vcd` расширением WaveTrace прямо в VS Code.

То же из терминала: `python run.py test` / `python run.py wave` (на Linux/macOS `python3`).
Предупреждения вида `Not enough words in the file` — штатные ($readmemb читает меньше слов, чем размер памяти).

## Структура
`rtl/` alu, register_file, program_counter, control_unit (FSM), cpu_core, rom, ram, memory_top, soc_top · `tb/tb_lcm.v` · `prog/` · `run.py`

## Посчитать НОК своих чисел
```
python run.py lcm 12 18      # выведет: РЕЗУЛЬТАТ ПРОЦЕССОРА: НОК(12, 18) = 36
```
Команда записывает числа в `prog/lcm_ram.mem` (двоично) и запускает процессор; результат сверяется с независимым эталоном в тестбенче. Числа 0..255; если НОК > 255 — флаг ошибки = 1.
