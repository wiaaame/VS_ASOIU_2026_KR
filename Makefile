# make asm | build | test | run | bot | wave
PY ?= python3

asm:
	$(PY) tools/asm.py sw/runner.asm   -o sw/runner.hex   --bin --lst
	$(PY) tools/asm.py sw/test_isa.asm -o sw/test_isa.hex --lst

build: asm
	iverilog -g2005 -o build/runner.vvp tb/tb_runner.v rtl/*.v
	iverilog -g2005 -o build/isa.vvp    tb/tb_isa.v    rtl/*.v

test: build
	vvp build/isa.vvp | grep -E "FAIL|PASS"
	vvp build/runner.vvp +BOT +FRAMES=1500 | grep -E "BOT|GAME"

run: build
	$(PY) tools/play.py

bot: build
	vvp build/runner.vvp +BOT +FRAMES=1500

wave: test
	gtkwave build/isa.vcd &

gui: build
	$(PY) tools/play_gui.py

demo: build
	$(PY) tools/play_gui.py --autoplay
