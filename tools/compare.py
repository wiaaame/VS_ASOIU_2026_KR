#!/usr/bin/env python3
"""Сравнивает машинный код, написанный вручную (.mem, двоичный), с выводом ассемблера (.hex)."""
import re, sys

def read_words(path, base):
    words = []
    for line in open(path, encoding="utf-8"):
        line = re.sub(r"//.*", "", line).strip().replace("_", "")
        if line:
            words.append(int(line, base))
    return words

hand = read_words(sys.argv[1], 2)
asm = read_words(sys.argv[2], 16)
ok = hand == asm
print(f"Вручную: {len(hand)} слов, ассемблер: {len(asm)} слов")
for i, (h, a) in enumerate(zip(hand, asm)):
    if h != a:
        print(f"  ОТЛИЧИЕ по адресу {i:02X}: вручную {h:04X}, ассемблер {a:04X}")
print("РЕЗУЛЬТАТ: машинный код СОВПАДАЕТ" if ok else "РЕЗУЛЬТАТ: НЕ СОВПАДАЕТ")
sys.exit(0 if ok else 1)
