#!/usr/bin/env python3
"""Запуск проекта (кросс-платформенно, без make):
   python run.py test    - компиляция + автотест НОК (консольный вывод)
   python run.py wave    - открыть временные диаграммы в GTKWave (build/lcm.vcd)
   python run.py lcm A B - посчитать НОК двух ваших чисел, например: python run.py lcm 12 18
   python run.py all     - test, затем wave
"""
import glob, os, shutil, subprocess, sys
os.chdir(os.path.dirname(os.path.abspath(__file__)))

def need(tool):
    if not shutil.which(tool):
        sys.exit(f"Не найден '{tool}' в PATH. Установите Icarus Verilog/GTKWave и перезапустите VS Code.")

def test():
    need("iverilog"); need("vvp")
    os.makedirs("build", exist_ok=True)
    rtl = sorted(glob.glob("rtl/*.v"))
    r = subprocess.run(["iverilog", "-g2012", "-Wall", "-o", "build/tb_lcm.vvp", "tb/tb_lcm.v"] + rtl)
    if r.returncode: sys.exit("Ошибка компиляции")
    subprocess.run(["vvp", "build/tb_lcm.vvp"])

def lcm(a, b):
    """Записывает A и B в prog/lcm_ram.mem (двоично) и запускает процессор."""
    a, b = int(a), int(b)
    if not (0 <= a <= 255 and 0 <= b <= 255):
        sys.exit("Числа должны быть от 0 до 255")
    with open("prog/lcm_ram.mem", "w", encoding="utf-8") as f:
        f.write(f"{a:08b}   // [0x00] A = {a}\n{b:08b}   // [0x01] B = {b}\n"
                "00000000   // [0x02] результат\n00000000   // [0x03] флаг ошибки\n")
    need("iverilog"); need("vvp")
    os.makedirs("build", exist_ok=True)
    r = subprocess.run(["iverilog", "-g2012", "-o", "build/tb_lcm.vvp", "tb/tb_lcm.v"] + sorted(glob.glob("rtl/*.v")))
    if r.returncode: sys.exit("Ошибка компиляции")
    out = subprocess.run(["vvp", "build/tb_lcm.vvp"], capture_output=True, text=True).stdout
    for line in out.splitlines():
        if line.startswith(("RAM до", "РЕЗУЛЬТАТ ПРОЦЕССОРА", "PASS: совпало", "FAIL: ожидалось")):
            print(line)
    print("(Если флаг ошибки = 1 - НОК не помещается в 8 бит, т.е. больше 255.)")

def wave():
    need("gtkwave")
    if not os.path.exists("build/lcm.vcd"): test()
    subprocess.Popen(["gtkwave", "build/lcm.vcd"])

cmd = sys.argv[1] if len(sys.argv) > 1 else "test"
if cmd == "lcm":
    if len(sys.argv) != 4: sys.exit("Использование: python run.py lcm A B")
    lcm(sys.argv[2], sys.argv[3]); sys.exit()
{"test": test, "wave": wave, "all": lambda: (test(), wave())}.get(cmd, lambda: sys.exit(__doc__))()
