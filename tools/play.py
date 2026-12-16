#!/usr/bin/env python3
"""
Интерактивный мост «клавиатура ПК <-> симулятор Verilog» (вариант 15, Logic Gate Emulator).

Скрипт запускает  vvp build/tb_interactive.vvp  и в лок-степе обменивается с ним строками:
  Python -> vvp : состояние кнопок/DIP (hex)       vvp -> Python : "STATE led a b dip cycles"
Состояние LED читается из СИМУЛИРУЕМОГО процессора, Python ничего не вычисляет сам.

Клавиши:  A - переключить кнопку A     B - переключить кнопку B
          M - сменить операцию (DIP: AND -> OR -> XOR -> 11)     Q - выход
Работает на Windows (msvcrt) и Linux/macOS (termios).
"""
import os
import subprocess
import sys
import time

VVP = "vvp"
SIM = os.path.join("build", "tb_interactive.vvp")
ROM = os.path.join("prog", "gates.hex")
OPS = ["AND", "OR", "XOR", "---"]
FPS = 20

# ------------------------------------------------------- ввод клавиатуры ---
if os.name == "nt":
    import msvcrt

    class Keys:
        def __enter__(self): return self
        def __exit__(self, *a): pass
        def get(self):
            keys = []
            while msvcrt.kbhit():
                keys.append(msvcrt.getwch().lower())
            return keys
else:
    import select
    import termios
    import tty

    class Keys:
        def __enter__(self):
            self.fd = sys.stdin.fileno()
            self.old = termios.tcgetattr(self.fd)
            tty.setcbreak(self.fd)
            return self
        def __exit__(self, *a):
            termios.tcsetattr(self.fd, termios.TCSADRAIN, self.old)
        def get(self):
            keys = []
            while select.select([sys.stdin], [], [], 0)[0]:
                keys.append(sys.stdin.read(1).lower())
            return keys


# ------------------------------------------------------------- отрисовка ---
def draw(a, b, dip, led, cycles, first=False):
    on = "\033[1;92m(  ON  )\033[0m"
    off = "\033[90m( off )\033[0m"
    btn = lambda v: "\033[1;93m[ PRESSED ]\033[0m" if v else "[ released]"
    lines = [
        "=== Logic Gate Emulator (процессор курсовой, программа gates.asm) ===",
        "",
        f"   Кнопка A (клавиша A): {btn(a)}",
        f"   Кнопка B (клавиша B): {btn(b)}",
        "",
        "   DIP (клавиша M):  " + "  ".join(
            (f"\033[7m {n} \033[0m" if i == dip else f" {n} ") for i, n in enumerate(OPS)),
        "",
        f"   Выражение:  {a} {OPS[dip] if dip < 3 else '???'} {b}  =  {led if dip < 3 else 0}",
        f"   LED (читается с MMIO 0xF3):   {on if led else off}",
        "",
        f"   Такт симулятора: {cycles}          [Q] - выход",
    ]
    out = ("\033[2J\033[H" if first else "\033[H") + "\n".join(l + "\033[K" for l in lines) + "\n"
    sys.stdout.write(out)
    sys.stdout.flush()


def main():
    if os.name == "nt":
        os.system("")                       # включить ANSI в консоли Windows
    for p in (SIM, ROM):
        if not os.path.exists(p):
            sys.exit(f"Не найден {p}. Запустите через:  python run.py play")
    try:
        sim = subprocess.Popen([VVP, SIM, f"+ROM={ROM}"], stdin=subprocess.PIPE,
                               stdout=subprocess.PIPE, text=True, bufsize=1)
    except FileNotFoundError:
        sys.exit("Не найден vvp (Icarus Verilog). Установите iverilog и добавьте в PATH.")

    # ждём READY (пропуская служебные строки vvp)
    for line in sim.stdout:
        if line.strip() == "READY":
            break

    a = b = dip = 0
    led, cycles = 0, 0
    first = True
    try:
        with Keys() as keys:
            while True:
                for k in keys.get():
                    if k == "q" or k == "\x03":
                        raise KeyboardInterrupt
                    if k == "a": a ^= 1
                    if k == "b": b ^= 1
                    if k == "m": dip = (dip + 1) % 4
                sim.stdin.write(f"{(dip << 2) | (b << 1) | a:x}\n")
                sim.stdin.flush()
                reply = sim.stdout.readline()
                if not reply:
                    break
                parts = reply.split()
                if parts and parts[0] == "STATE":
                    led, cycles = int(parts[1]), int(parts[5])
                draw(a, b, dip, led, cycles, first)
                first = False
                time.sleep(1.0 / FPS)
    except KeyboardInterrupt:
        pass
    finally:
        try:
            sim.stdin.close()
            sim.wait(timeout=3)
        except Exception:
            sim.kill()
        print("\nСимуляция завершена.")


if __name__ == "__main__":
    main()
