#!/usr/bin/env python3
"""Запуск проекта (кросс-платформенно, без make):
   python run.py asm    - ассемблирование gates.asm + сравнение с ручным машинным кодом
   python run.py test   - автотест всех комбинаций A, B, DIP (консоль)
   python run.py play   - ИНТЕРАКТИВНАЯ симуляция (запускать в терминале!)
   python run.py wave   - временные диаграммы в GTKWave
"""
import glob, os, shutil, subprocess, sys
os.chdir(os.path.dirname(os.path.abspath(__file__)))
PY = sys.executable

def need(tool):
    if not shutil.which(tool):
        sys.exit(f"Не найден '{tool}' в PATH. Установите Icarus Verilog/GTKWave и перезапустите VS Code.")

def asm():
    for a in (["asm/assembler.py", "asm/gates.asm", "-o", "prog/gates.hex", "-l", "prog/gates.lst"],
              ["tools/compare.py", "prog/gates_machine.mem", "prog/gates.hex"]):
        if subprocess.run([PY] + a).returncode: sys.exit(1)

def build(tb, out):
    need("iverilog")
    os.makedirs("build", exist_ok=True)
    r = subprocess.run(["iverilog", "-g2012", "-Wall", "-o", out, tb] + sorted(glob.glob("rtl/*.v")))
    if r.returncode: sys.exit("Ошибка компиляции")

def test():
    asm(); build("tb/tb_gates.v", "build/tb_gates.vvp"); need("vvp")
    subprocess.run(["vvp", "build/tb_gates.vvp"])

def play():
    asm(); build("tb/tb_interactive.v", "build/tb_interactive.vvp"); need("vvp")
    subprocess.run([PY, "tools/play.py"])

def wave():
    need("gtkwave")
    if not os.path.exists("build/gates.vcd"): test()
    subprocess.Popen(["gtkwave", "build/gates.vcd"])

cmd = sys.argv[1] if len(sys.argv) > 1 else "test"
{"asm": asm, "test": test, "play": play, "wave": wave}.get(cmd, lambda: sys.exit(__doc__))()
