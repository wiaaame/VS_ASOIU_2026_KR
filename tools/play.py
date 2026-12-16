#!/usr/bin/env python3
"""Интерактивный мост: клавиатура ПК <-> Verilog-симуляция процессора.

Запускает `vvp build/runner.vvp` и общается с ним через stdin/stdout:
  симулятор -> мост :  "F <циклов> <score> <over> <16 ячеек LED>"   (кадр готов)
  мост -> симулятор :  'J' (прыжок) / '.' (ничего) / 'Q' (выход)
Время кадра = (число тактов процессора за кадр) / --hz, поэтому задержка, которую
считает кастомная инструкция SPEED_ACCEL, реально ускоряет игру.

Управление: ПРОБЕЛ / W / ↑ — прыжок, Q или Esc — выход.
"""
import argparse, os, subprocess, sys, time

IS_WIN = os.name == "nt"
if IS_WIN:
    import msvcrt
else:
    import select, termios, tty


class Keys:
    def __enter__(self):
        if not IS_WIN and sys.stdin.isatty():
            self.fd = sys.stdin.fileno()
            self.old = termios.tcgetattr(self.fd)
            tty.setcbreak(self.fd)
        else:
            self.old = None
        return self

    def __exit__(self, *a):
        if not IS_WIN and self.old is not None:
            termios.tcsetattr(self.fd, termios.TCSADRAIN, self.old)

    def poll(self):
        """Возвращает список нажатых символов без блокировки."""
        out = []
        if IS_WIN:
            while msvcrt.kbhit():
                ch = msvcrt.getwch()
                if ch in ("\x00", "\xe0"):          # стрелки
                    ch = {"H": "UP"}.get(msvcrt.getwch(), "")
                out.append(ch)
        elif self.old is not None:
            while select.select([sys.stdin], [], [], 0)[0]:
                ch = sys.stdin.read(1)
                if ch == "\x1b":                    # Esc или стрелка
                    if select.select([sys.stdin], [], [], 0.001)[0]:
                        seq = sys.stdin.read(2)
                        ch = "UP" if seq == "[A" else ""
                out.append(ch)
        return out


GREEN, RED, YEL, DIM, RST = "\x1b[32m", "\x1b[31m", "\x1b[33m", "\x1b[90m", "\x1b[0m"


def render(cells, score, over, frame_ms):
    air = "".join(f"{GREEN}D{RST}" if c == 3 else " " for c in cells)
    gnd = ""
    for c in cells:
        gnd += {0: f"{DIM}_{RST}", 1: f"{YEL}#{RST}", 2: f"{GREEN}D{RST}",
                3: f"{DIM}_{RST}", 5: f"{RED}X{RST}"}.get(c, "?")
    led = "".join("●" if c else "○" for c in cells)
    s = ["\x1b[H",
         f"  RUNNER on custom SoC   score: {score:<4} frame: {frame_ms:4.0f} ms  \x1b[K\n",
         f"  |{air}|\x1b[K\n",
         f"  |{gnd}|\x1b[K\n",
         f"  1x16 LED: {led}\x1b[K\n",
         ("  " + RED + "GAME OVER — нажмите ПРОБЕЛ для рестарта" + RST if over
          else "  ПРОБЕЛ/W/↑ = прыжок, Q = выход                   ") + "\x1b[K\n"]
    sys.stdout.write("".join(s))
    sys.stdout.flush()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vvp", default="build/runner.vvp")
    ap.add_argument("--hex", default="sw/runner.hex")
    ap.add_argument("--hz", type=float, default=2000.0,
                    help="частота «тактов» процессора для темпа игры (больше = быстрее)")
    ap.add_argument("--max-frames", type=int, default=0, help="для отладки")
    a = ap.parse_args()
    if not os.path.exists(a.vvp):
        sys.exit("Нет build/runner.vvp — выполните `make build` (нужен Icarus Verilog).")
    if IS_WIN:
        os.system("")  # включить ANSI в консоли Windows
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass

    sim = subprocess.Popen(["vvp", a.vvp, f"+HEX={a.hex}"], stdin=subprocess.PIPE,
                           stdout=subprocess.PIPE, bufsize=0)
    sys.stdout.write("\x1b[2J\x1b[?25l")
    due, n = time.monotonic(), 0
    try:
        with Keys() as keys:
            pressed = False
            while True:
                line = sim.stdout.readline().decode(errors="ignore").strip()
                if not line:
                    break
                if not line.startswith("F "):
                    continue
                _, cyc, score, over, cells = line.split()
                cyc, score, over = int(cyc), int(score), int(over)
                cells = [int(ch, 16) for ch in cells]
                due += cyc / a.hz
                quit_ = False
                while time.monotonic() < due:      # ждём конец кадра, собирая клавиши
                    for k in keys.poll():
                        if k.lower() == "q" or k == "\x03":
                            quit_ = True
                        elif k in (" ", "w", "W", "UP"):
                            pressed = True
                    time.sleep(0.004)
                if due < time.monotonic() - 0.5:   # отстали (загрузка CPU) — не копим долг
                    due = time.monotonic()
                render(cells, score, over, cyc / a.hz * 1000)
                sim.stdin.write(b"Q\n" if quit_ else (b"J\n" if pressed else b".\n"))
                sim.stdin.flush()
                pressed = False
                n += 1
                if quit_ or (a.max_frames and n >= a.max_frames):
                    break
    except (KeyboardInterrupt, BrokenPipeError):
        pass
    finally:
        sys.stdout.write("\x1b[?25h\n")
        try:
            sim.stdin.write(b"Q\n"); sim.stdin.flush()
        except Exception:
            pass
        sim.terminate()


if __name__ == "__main__":
    main()
