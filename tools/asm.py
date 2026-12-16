#!/usr/bin/env python3
"""Ассемблер для процессора Runner-SoC (16-bit инструкции, 8 регистров по 8 бит).

Возможности: метки, комментарии (; или //), .equ, выражения (+ - * | & << >>),
числа 10/0x/0b, псевдоинструкции MOV/CLR/INC/DEC, листинг, $readmemh/$readmemb.

Использование:  python3 tools/asm.py sw/runner.asm -o sw/runner.hex [--bin] [--lst]
"""
import argparse, re, sys

ROM_SIZE = 256
# мнемоника -> (opcode, формат)
#  R: rd,rs,rt   R2: rd,rs   I8: rd,imm8   M: ra,rb,off6   J: addr   F: rd,rs,func
OPS = {
    "NOP":  (0x0, "N"),   "ADD": (0x1, "R"),  "SUB": (0x2, "R"),  "AND": (0x3, "R"),
    "OR":   (0x4, "R"),   "XOR": (0x5, "R"),  "NOT": (0x6, "R2"), "LDI": (0x7, "I8"),
    "ADDI": (0x8, "I8"),  "LD":  (0x9, "M"),  "ST":  (0xA, "M"),  "JMP": (0xB, "J"),
    "BEQ":  (0xC, "B"),   "BNE": (0xD, "B"),  "SPEED": (0xE, "R2"),
    "SHL":  (0xF, "F0"),  "SHR": (0xF, "F1"), "HALT": (0xF, "F7"),
}
REG = re.compile(r"^R([0-7])$", re.I)


class AsmError(Exception):
    pass


def strip(line):
    line = line.split(";")[0].split("//")[0]
    return line.strip()


def expand(mn, args):
    """Псевдоинструкции -> реальные."""
    if mn == "MOV":
        return "ADD", [args[0], args[1], "R0"]
    if mn == "CLR":
        return "XOR", [args[0], args[0], args[0]]
    if mn == "INC":
        return "ADDI", [args[0], "1"]
    if mn == "DEC":
        return "ADDI", [args[0], "-1"]
    return mn, args


def parse(src):
    items, labels, syms = [], {}, {}
    pc = 0
    for no, raw in enumerate(src.splitlines(), 1):
        line = strip(raw)
        while True:
            m = re.match(r"^([A-Za-z_]\w*)\s*:\s*(.*)$", line)
            if not m:
                break
            if m.group(1) in labels:
                raise AsmError(f"{no}: метка {m.group(1)} определена дважды")
            labels[m.group(1)] = pc
            line = m.group(2)
        if not line:
            continue
        if line.lower().startswith(".equ"):
            m = re.match(r"^\.equ\s+(\w+)\s*,?\s*(.+)$", line, re.I)
            if not m:
                raise AsmError(f"{no}: неверный .equ")
            syms[m.group(1)] = ("expr", m.group(2), no)
            continue
        parts = line.split(None, 1)
        mn = parts[0].upper()
        args = [a.strip() for a in parts[1].split(",")] if len(parts) > 1 else []
        mn, args = expand(mn, args)
        if mn not in OPS:
            raise AsmError(f"{no}: неизвестная инструкция {mn}")
        items.append((pc, no, mn, args, raw.rstrip()))
        pc += 1
    return items, labels, syms


def make_eval(labels, syms):
    cache = {}

    def value(expr, no):
        names = {}
        for t in set(re.findall(r"[A-Za-z_]\w*", expr)):
            if t in labels:
                names[t] = labels[t]
            elif t in syms:
                if t not in cache:
                    cache[t] = value(syms[t][1], syms[t][2])
                names[t] = cache[t]
        e = expr
        if not re.fullmatch(r"[\w\s+\-*|&<>()~]+", e):
            raise AsmError(f"{no}: недопустимое выражение '{expr}'")
        try:
            return int(eval(e, {"__builtins__": {}}, names))
        except NameError as ex:
            raise AsmError(f"{no}: неизвестный символ в '{expr}' ({ex})")
        except Exception as ex:
            raise AsmError(f"{no}: ошибка выражения '{expr}': {ex}")
    return value


def reg(tok, no):
    m = REG.match(tok)
    if not m:
        raise AsmError(f"{no}: ожидался регистр R0..R7, получено '{tok}'")
    return int(m.group(1))


def need(args, n, mn, no):
    if len(args) != n:
        raise AsmError(f"{no}: {mn} требует {n} операнд(а), получено {len(args)}")


def encode(pc, no, mn, args, value):
    op, fmt = OPS[mn]
    w = op << 12
    if fmt == "N":
        need(args, 0, mn, no)
    elif fmt == "R":
        need(args, 3, mn, no)
        w |= reg(args[0], no) << 9 | reg(args[1], no) << 6 | reg(args[2], no) << 3
    elif fmt == "R2":
        need(args, 2, mn, no)
        w |= reg(args[0], no) << 9 | reg(args[1], no) << 6
    elif fmt == "I8":
        need(args, 2, mn, no)
        v = value(args[1], no)
        if not -128 <= v <= 255:
            raise AsmError(f"{no}: константа {v} не влезает в 8 бит")
        w |= reg(args[0], no) << 9 | (v & 0xFF)
    elif fmt == "M":  # LD/ST ra, rb, off
        need(args, 3, mn, no)
        off = value(args[2], no)
        if not -32 <= off <= 31:
            raise AsmError(f"{no}: смещение {off} вне диапазона -32..31")
        w |= reg(args[0], no) << 9 | reg(args[1], no) << 6 | (off & 0x3F)
    elif fmt == "J":
        need(args, 1, mn, no)
        a = value(args[0], no)
        if not 0 <= a < ROM_SIZE:
            raise AsmError(f"{no}: адрес перехода {a} вне ROM")
        w |= a
    elif fmt == "B":
        need(args, 3, mn, no)
        tgt = value(args[2], no)
        off = tgt - (pc + 1)
        if not -32 <= off <= 31:
            raise AsmError(f"{no}: ветвление слишком далеко ({off} слов); "
                           f"используйте инвертированное условие + JMP")
        w |= reg(args[0], no) << 9 | reg(args[1], no) << 6 | (off & 0x3F)
    elif fmt.startswith("F"):
        func = int(fmt[1])
        if func == 7:
            need(args, 0, mn, no)
        else:
            need(args, 2, mn, no)
            w |= reg(args[0], no) << 9 | reg(args[1], no) << 6
        w |= func
    return w


def assemble(src):
    items, labels, syms = parse(src)
    if len(items) > ROM_SIZE:
        raise AsmError(f"программа ({len(items)} слов) не влезает в ROM ({ROM_SIZE})")
    value = make_eval(labels, syms)
    words = [(pc, encode(pc, no, mn, a, value), raw) for pc, no, mn, a, raw in items]
    return words, labels


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("-o", "--out", required=True, help="выходной .hex ($readmemh)")
    ap.add_argument("--bin", action="store_true", help="также .bin ($readmemb)")
    ap.add_argument("--lst", action="store_true", help="также листинг .lst")
    a = ap.parse_args()
    try:
        words, labels = assemble(open(a.src, encoding="utf-8").read())
    except AsmError as e:
        sys.exit(f"Ошибка ассемблера: {e}")
    mem = [0] * ROM_SIZE
    for pc, w, _ in words:
        mem[pc] = w
    base = a.out.rsplit(".", 1)[0]
    with open(a.out, "w") as f:
        f.write("\n".join(f"{w:04x}" for w in mem) + "\n")
    if a.bin:
        with open(base + ".bin", "w") as f:
            f.write("\n".join(f"{w:016b}" for w in mem) + "\n")
    if a.lst:
        inv = {}
        for k, v in labels.items():
            inv.setdefault(v, []).append(k)
        with open(base + ".lst", "w", encoding="utf-8") as f:
            for pc, w, raw in words:
                for l in inv.get(pc, []):
                    f.write(f"            {l}:\n")
                f.write(f"{pc:02X}: {w:04X}  {w:016b}   {raw.strip()}\n")
    print(f"OK: {len(words)} инструкций -> {a.out}")


if __name__ == "__main__":
    main()
