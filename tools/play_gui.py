#!/usr/bin/env python3
"""Графический мост (pygame): окно в стиле Chrome Dino поверх симуляции Verilog-процессора.

Протокол тот же, что у play.py: симулятор печатает кадр "F <циклов> <score> <over> <16 ячеек>"
и ждёт ответ 'J' / '.' / 'Q'. Окно только РИСУЕТ то, что процессор записал в видеопамять
1x16 (0x80..0x8F): позиции кактуса и динозавра берутся из ячеек, а между кадрами плавно
интерполируются (прыжок — парабола). Логика игры целиком на процессоре.

Управление: ПРОБЕЛ / ↑ / W — прыжок (и рестарт после проигрыша), Esc / Q — выход.
"""
import argparse, os, subprocess, sys, time
import pygame

BG, FG, DIM = (32, 33, 36), (172, 172, 172), (95, 99, 104)
CELL, W, H, GROUND, S = 50, 800, 300, 230, 3   # S - масштаб пиксель-арта

DINO_A = [
"..........########", ".........##.######", ".........#########", ".........#########",
".........####.....", ".........#######..", "#.......#####.....", "#......######.....",
"##....#########.#.", "###..###########..", "#################.", ".###############..",
"..#############...", "...###########....", "....#########.....",
".....###..##......", ".....##....#......", ".....##...........", ".....##...........",
]
DINO_B = DINO_A[:15] + [".....###..###.....", ".....##...........", ".....##....#......", "..........##......"]
DINO_BODY = DINO_A[:15]


def sprite(rows, color):
    surf = pygame.Surface((len(rows[0]) * S, len(rows) * S), pygame.SRCALPHA)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == "#":
                surf.fill(color, (x * S, y * S, S, S))
    return surf


def make_cactus(color):
    s = pygame.Surface((8 * S * 2 + 2, 16 * S), pygame.SRCALPHA)
    cx = s.get_width() // 2
    s.fill(color, (cx - 2 * S, 0, 4 * S, 16 * S))             # ствол
    s.fill(color, (cx - 6 * S, 5 * S, 2 * S, 5 * S))           # левая рука
    s.fill(color, (cx - 6 * S, 8 * S, 6 * S, 2 * S))
    s.fill(color, (cx + 4 * S, 3 * S, 2 * S, 6 * S))           # правая рука
    s.fill(color, (cx + 2 * S, 7 * S, 4 * S, 2 * S))
    return s


def cactus_x(cells):
    for i, c in enumerate(cells):
        if c == 1:
            return i
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vvp", default="build/runner.vvp")
    ap.add_argument("--hex", default="sw/runner.hex")
    ap.add_argument("--hz", type=float, default=2000.0, help="темп игры (такты/сек)")
    ap.add_argument("--autoplay", action="store_true", help="бот играет сам (демо)")
    ap.add_argument("--frames", type=int, default=0, help="выйти после N кадров (отладка)")
    ap.add_argument("--shot", default="", help="сохранить скриншот: путь.png@номер_кадра")
    a = ap.parse_args()
    if not os.path.exists(a.vvp):
        sys.exit("Нет build/runner.vvp — выполните `make build`.")

    pygame.init()
    screen = pygame.display.set_mode((W, H))
    pygame.display.set_caption("Runner — SoC на Verilog")
    clock = pygame.time.Clock()
    font = pygame.font.SysFont("consolas,dejavusansmono,monospace", 22, bold=True)
    big = pygame.font.SysFont("consolas,dejavusansmono,monospace", 30, bold=True)
    dino_a, dino_b = sprite(DINO_A, FG), sprite(DINO_B, FG)
    dino_air = sprite(DINO_BODY + DINO_A[15:], FG)
    dino_dead = sprite(DINO_BODY + DINO_A[15:], (200, 90, 90))
    cactus = make_cactus(FG)
    cloud = pygame.Surface((70, 20), pygame.SRCALPHA)
    pygame.draw.ellipse(cloud, DIM, (0, 6, 70, 14), 2)
    pygame.draw.ellipse(cloud, DIM, (20, 0, 34, 16), 2)

    sim = subprocess.Popen(["vvp", a.vvp, f"+HEX={a.hex}"], stdin=subprocess.PIPE,
                           stdout=subprocess.PIPE, bufsize=0)

    def read_frame():
        while True:
            line = sim.stdout.readline().decode(errors="ignore").strip()
            if not line:
                return None
            if line.startswith("F "):
                _, cyc, sc, ov, cells = line.split()
                return int(cyc), int(sc), int(ov), [int(ch, 16) for ch in cells]

    cur = read_frame()
    if cur is None:
        sys.exit("Симулятор не запустился")
    prev = cur
    dur = max(cur[0] / a.hz, 0.02)
    t0 = time.monotonic()
    pressed, n, air_k, scroll, shot_done = False, 0, 0, 0.0, False
    best, running = 0, True
    shot_path, shot_n = (a.shot.split("@") + ["60"])[:2] if a.shot else ("", 0)

    while running:
        for ev in pygame.event.get():
            if ev.type == pygame.QUIT:
                running = False
            elif ev.type == pygame.KEYDOWN:
                if ev.key in (pygame.K_ESCAPE, pygame.K_q):
                    running = False
                elif ev.key in (pygame.K_SPACE, pygame.K_UP, pygame.K_w):
                    pressed = True
        now = time.monotonic()
        p = min(1.0, (now - t0) / dur)
        cyc, score, over, cells = cur
        pcells = prev[3]

        # --- позиции из видеопамяти + интерполяция между кадрами ---
        cx_cur, cx_prev = cactus_x(cells), cactus_x(pcells)
        fx = None
        if cx_cur is not None:
            start = cx_prev if cx_prev is not None else cx_cur + 1
            fx = start + (cx_cur - start) * p if start - cx_cur == 1 else cx_cur
        elif cx_prev == 1:                 # кактус ушёл за край (x -> 0)
            fx = 1 - p
        in_air = 3 in cells
        h = 0.0
        if in_air:
            t = (air_k + p) / 5.0
            h = 4 * 95 * t * (1 - t)
        dead = over == 1

        # --- рисование ---
        screen.fill(BG)
        pygame.draw.line(screen, FG, (0, GROUND + 2), (W, GROUND + 2), 2)
        for i in range(0, 16, 3):          # «камешки» на земле, едут влево
            gx = (i * 61 - (n * CELL + p * CELL)) % W
            pygame.draw.line(screen, DIM, (gx, GROUND + 14 + (i % 2) * 8), (gx + 10, GROUND + 14 + (i % 2) * 8), 2)
        for k, y in ((0, 60), (1, 95)):    # облака
            cxp = (W - ((n * 6 + p * 6) % (W + 140)) + k * 400) % (W + 140) - 70
            screen.blit(cloud, (cxp, y))
        if fx is not None:
            screen.blit(cactus, (fx * CELL + CELL // 2 - cactus.get_width() // 2, GROUND - cactus.get_height() + 2))
        dx = 2 * CELL + CELL // 2 - dino_a.get_width() // 2
        if dead:
            spr = dino_dead
        elif in_air:
            spr = dino_air
        else:
            spr = dino_a if n % 2 == 0 else dino_b
        screen.blit(spr, (dx, GROUND - spr.get_height() + 2 - h))
        txt = font.render(f"HI {best:05d}  {score:05d}", True, FG)
        screen.blit(txt, (W - txt.get_width() - 20, 20))
        if dead:
            m = big.render("G A M E   O V E R", True, FG)
            screen.blit(m, ((W - m.get_width()) // 2, 110))
            m2 = font.render("ПРОБЕЛ — заново", True, DIM)
            screen.blit(m2, ((W - m2.get_width()) // 2, 150))
        pygame.display.flip()
        if shot_path and not shot_done and n >= int(shot_n) and p > 0.5 and (in_air or n > 400):
            pygame.image.save(screen, shot_path)
            shot_done = True

        # --- конец интервала кадра: ответ процессору, следующий кадр ---
        if p >= 1.0:
            best = max(best, score)
            if a.autoplay and (over or cells[5] == 1):
                pressed = True
            sim.stdin.write(b"J\n" if pressed else b".\n")
            sim.stdin.flush()
            pressed = False
            nxt = read_frame()
            if nxt is None:
                break
            air_k = air_k + 1 if 3 in nxt[3] and 3 in cells else 0
            prev, cur = cur, nxt
            t0 += dur
            if time.monotonic() - t0 > 0.5:
                t0 = time.monotonic()
            dur = max(nxt[0] / a.hz, 0.02)
            n += 1
            if a.frames and n >= a.frames:
                break
        clock.tick(60)

    try:
        sim.stdin.write(b"Q\n"); sim.stdin.flush()
    except Exception:
        pass
    sim.terminate()
    pygame.quit()


if __name__ == "__main__":
    main()
