# Курсовая, оценка 4 — вариант 15: Logic Gate Emulator (свой ассемблер)

Читает 2 кнопки (A, B) и DIP-переключатель (операция AND/OR/XOR), выводит результат на LED через MMIO.
Программа `asm/gates.asm` собирается собственным ассемблером `asm/assembler.py`; результат сверяется с
ручным машинным кодом `prog/gates_machine.mem`.

MMIO: `0xF0` BTN_A · `0xF1` BTN_B · `0xF2` DIP[1:0] (00 AND, 01 OR, 10 XOR, 11 → LED=0) · `0xF3` LED.

## Запуск в VS Code
1. Установите **Icarus Verilog** (Windows: https://bleyer.org/icarus/ с галочкой «Add to PATH»; Ubuntu: `sudo apt install iverilog gtkwave`; macOS: `brew install icarus-verilog gtkwave`), **GTKWave**, **Python 3**.
2. VS Code → *File → Open Folder…* → папка `kr4_gates`. Установите рекомендованные расширения, перезапустите VS Code.
3. *Terminal → Run Task…*:
   * **«Ассемблер + сверка с ручным кодом»** — собирает `prog/gates.hex`, листинг `prog/gates.lst`, пишет «машинный код СОВПАДАЕТ».
   * **«Автотест (все комбинации)»** (`Ctrl+Shift+B`) — 16 комбинаций, итог `ВСЕ ТЕСТЫ ПРОЙДЕНЫ: 16/16`.
   * **«ИГРАТЬ (интерактив)»** — живая симуляция.
   * **«Временные диаграммы (GTKWave)»** — `build/gates.vcd`.
4. **Интерактив:** управление клавишами работает только в терминале VS Code (задача открывает его сама, кликните в него мышью, чтобы он был в фокусе):
   `A` — кнопка A вкл/выкл · `B` — кнопка B · `M` — сменить операцию AND→OR→XOR→11 · `Q` — выход.
   Для записи демонстрации используйте экран/видеозахват.

То же из терминала: `python run.py asm | test | play | wave` (на Linux/macOS `python3`).
Если в Windows не отображаются цвета — используйте Windows Terminal или встроенный терминал VS Code (PowerShell).

## Структура
`rtl/` процессор + mmio · `tb/tb_gates.v` (автотест) · `tb/tb_interactive.v` (мост) · `asm/` ассемблер и программа · `tools/play.py`, `tools/compare.py` · `run.py`
 