#!/usr/bin/env python3
"""
Ассемблер для 8-битного процессора курсовой работы.

Возможности:
  * метки (label:), комментарии (; ... , // ... , # ...)
  * числа: 10, 0x1F, 0b101, отрицательные, простые выражения (A+1, LED-2)
  * директива  .equ ИМЯ, значение   - именованные константы
  * директива  .org адрес           - задать адрес следующей команды
  * псевдоинструкции: MOV rd,rs | CLR rd | INC rd | DEC rd
  * вывод: .hex ($readmemh) или .bin ($readmemb), + листинг (-l)

Использование:
  python assembler.py prog.asm -o prog.hex
  python assembler.py prog.asm -o prog.bin -f bin -l prog.lst
"""
import argparse
import re
import sys

# ---------------------------------------------------------------- ISA ------
R_OPS = {"ADD": 0x0, "SUB": 0x1, "AND": 0x2, "OR": 0x3, "XOR": 0x4, "SLT": 0x6}
OP_NOT, OP_LDI, OP_ADDI, OP_LOAD, OP_STORE = 0x5, 0x7, 0x8, 0x9, 0xA
OP_BEQ, OP_BNE, OP_JMP, OP_NOP, OP_HALT = 0xB, 0xC, 0xD, 0xE, 0xF
ROM_SIZE = 256


class AsmError(Exception):
    pass


def err(lineno, msg):
    raise AsmError(f"строка {lineno}: {msg}")


# ------------------------------------------------------------ разбор -------
def strip_comment(line):
    for mark in (";", "//", "#"):
        pos = line.find(mark)
        if pos != -1:
            line = line[:pos]
    return line.strip()


def parse_reg(tok, lineno):
    m = re.fullmatch(r"[rR]([0-7])", tok.strip())
    if not m:
        err(lineno, f"ожидался регистр R0..R7, получено '{tok}'")
    return int(m.group(1))


def eval_expr(expr, consts, labels, lineno):
    """Простейшие выражения: сумма/разность чисел, констант и меток."""
    expr = expr.strip()
    if not expr:
        err(lineno, "пустое выражение")
    terms = re.findall(r"[+-]?\s*[^+-]+", expr)
    if "".join(t.replace(" ", "") for t in terms) != expr.replace(" ", ""):
        err(lineno, f"не удалось разобрать выражение '{expr}'")
    total = 0
    for t in terms:
        t = t.replace(" ", "")
        sign = -1 if t.startswith("-") else 1
        t = t.lstrip("+-")
        if re.fullmatch(r"0[xX][0-9a-fA-F]+", t):
            v = int(t, 16)
        elif re.fullmatch(r"0[bB][01]+", t):
            v = int(t, 2)
        elif re.fullmatch(r"\d+", t):
            v = int(t)
        elif t in consts:
            v = consts[t]
        elif t in labels:
            v = labels[t]
        else:
            err(lineno, f"неизвестный символ '{t}'")
        total += sign * v
    return total


def split_operands(s):
    """Разделить по запятым, не трогая запятые внутри [...]"""
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch == "[":
            depth += 1
        elif ch == "]":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def parse_mem(tok, consts, labels, lineno):
    m = re.fullmatch(r"\[\s*([rR][0-7])\s*(?:\+\s*(.+?))?\s*\]", tok.strip())
    if not m:
        err(lineno, f"ожидался операнд памяти [Rn+смещение], получено '{tok}'")
    base = parse_reg(m.group(1), lineno)
    off = eval_expr(m.group(2), consts, labels, lineno) if m.group(2) else 0
    if not 0 <= off <= 63:
        err(lineno, f"смещение {off} вне диапазона 0..63")
    return base, off


# ----------------------------------------------------------- кодирование ---
def encode(mnem, ops, pc, consts, labels, lineno):
    # ---- псевдоинструкции -> реальные
    if mnem == "MOV":
        mnem, ops = "ADD", [ops[0], ops[1], "R0"] if len(ops) == 2 else ops
    elif mnem == "CLR":
        mnem, ops = "ADD", [ops[0], "R0", "R0"] if len(ops) == 1 else ops
    elif mnem == "INC":
        mnem, ops = "ADDI", [ops[0], "1"] if len(ops) == 1 else ops
    elif mnem == "DEC":
        mnem, ops = "ADDI", [ops[0], "-1"] if len(ops) == 1 else ops

    def need(n):
        if len(ops) != n:
            err(lineno, f"{mnem}: ожидалось операндов: {n}, получено {len(ops)}")

    if mnem in R_OPS:                                   # op rd, rs, rt
        need(3)
        rd, rs, rt = (parse_reg(o, lineno) for o in ops)
        return (R_OPS[mnem] << 12) | (rd << 9) | (rs << 6) | (rt << 3)
    if mnem == "NOT":                                   # NOT rd, rs
        need(2)
        rd, rs = parse_reg(ops[0], lineno), parse_reg(ops[1], lineno)
        return (OP_NOT << 12) | (rd << 9) | (rs << 6)
    if mnem in ("LDI", "ADDI"):                         # op rd, imm8
        need(2)
        rd = parse_reg(ops[0], lineno)
        imm = eval_expr(ops[1], consts, labels, lineno)
        if not -128 <= imm <= 255:
            err(lineno, f"константа {imm} не помещается в 8 бит")
        op = OP_LDI if mnem == "LDI" else OP_ADDI
        return (op << 12) | (rd << 9) | (imm & 0xFF)
    if mnem in ("LOAD", "STORE"):                       # op rd, [rs+imm6]
        need(2)
        rd = parse_reg(ops[0], lineno)
        base, off = parse_mem(ops[1], consts, labels, lineno)
        op = OP_LOAD if mnem == "LOAD" else OP_STORE
        return (op << 12) | (rd << 9) | (base << 6) | off
    if mnem in ("BEQ", "BNE"):                          # op ra, rb, label
        need(3)
        ra, rb = parse_reg(ops[0], lineno), parse_reg(ops[1], lineno)
        target = eval_expr(ops[2], consts, labels, lineno)
        off = target - (pc + 1)
        if not -32 <= off <= 31:
            err(lineno, f"переход слишком далеко (смещение {off}, допустимо -32..31)")
        op = OP_BEQ if mnem == "BEQ" else OP_BNE
        return (op << 12) | (ra << 9) | (rb << 6) | (off & 0x3F)
    if mnem == "JMP":
        need(1)
        target = eval_expr(ops[0], consts, labels, lineno)
        if not 0 <= target < ROM_SIZE:
            err(lineno, f"адрес перехода {target} вне ROM")
        return (OP_JMP << 12) | target
    if mnem == "NOP":
        need(0)
        return OP_NOP << 12
    if mnem == "HALT":
        need(0)
        return OP_HALT << 12
    err(lineno, f"неизвестная мнемоника '{mnem}'")


# ------------------------------------------------------------ ассемблер ----
def assemble(text):
    consts, labels, items = {}, {}, []
    pc = 0
    # проход 1: метки, константы, размеры
    for lineno, raw in enumerate(text.splitlines(), 1):
        line = strip_comment(raw)
        while True:                                     # метка(и) в начале строки
            m = re.match(r"([A-Za-z_]\w*)\s*:\s*(.*)", line)
            if not m:
                break
            name = m.group(1)
            if name in labels or name in consts:
                err(lineno, f"символ '{name}' уже определён")
            labels[name] = pc
            line = m.group(2)
        if not line:
            continue
        parts = line.split(None, 1)
        head = parts[0].upper()
        rest = parts[1] if len(parts) > 1 else ""
        if head == ".EQU":
            ops = split_operands(rest)
            if len(ops) != 2:
                err(lineno, ".equ ожидает: .equ ИМЯ, значение")
            if ops[0] in consts or ops[0] in labels:
                err(lineno, f"символ '{ops[0]}' уже определён")
            consts[ops[0]] = eval_expr(ops[1], consts, labels, lineno)
        elif head == ".ORG":
            pc = eval_expr(rest, consts, labels, lineno)
        else:
            items.append((pc, lineno, raw.rstrip(), head, split_operands(rest)))
            pc += 1
    # проход 2: кодирование
    rom = {}
    listing = []
    for pc, lineno, raw, mnem, ops in items:
        if pc >= ROM_SIZE:
            err(lineno, "программа не помещается в ROM (256 слов)")
        word = encode(mnem, ops, pc, consts, labels, lineno)
        rom[pc] = word
        listing.append(f"{pc:02X}: {word:04X}  {word:016b}   {strip_comment(raw)}")
    return rom, listing, labels


def main():
    ap = argparse.ArgumentParser(description="Ассемблер курсового процессора")
    ap.add_argument("source")
    ap.add_argument("-o", "--output", required=True)
    ap.add_argument("-f", "--format", choices=["hex", "bin"], default=None,
                    help="hex ($readmemh) или bin ($readmemb); по умолчанию по расширению")
    ap.add_argument("-l", "--listing", help="файл листинга")
    args = ap.parse_args()

    fmt = args.format or ("bin" if args.output.lower().endswith((".bin", ".mem")) else "hex")
    try:
        with open(args.source, encoding="utf-8") as f:
            rom, listing, labels = assemble(f.read())
    except AsmError as e:
        print(f"Ошибка ассемблера: {e}", file=sys.stderr)
        sys.exit(1)

    size = max(rom) + 1 if rom else 0
    with open(args.output, "w") as f:
        for a in range(size):
            w = rom.get(a, 0xE000)                      # дыры заполняем NOP
            f.write(f"{w:04X}\n" if fmt == "hex" else f"{w:016b}\n")
    if args.listing:
        with open(args.listing, "w", encoding="utf-8") as f:
            f.write("\n".join(listing) + "\n\nМетки:\n")
            for k, v in sorted(labels.items(), key=lambda kv: kv[1]):
                f.write(f"  {k:<12} = 0x{v:02X}\n")
    print(f"OK: {args.source} -> {args.output} ({size} слов, формат {fmt})")


if __name__ == "__main__":
    main()
