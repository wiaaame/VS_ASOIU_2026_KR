// ============================================================================
// tb_interactive.v - ИНТЕРАКТИВНЫЙ мост симулятор <-> клавиатура ПК.
// Протокол по stdin/stdout (покадровый, синхронный):
//   <- stdin : одна строка с hex-числом: бит0=кнопка A, бит1=кнопка B, биты[3:2]=DIP
//   -> stdout: после FRAME_CYCLES тактов печатается строка "STATE <led> <a> <b> <dip> <cycles>"
// Управляет им tools/play.py (но можно и вручную: запустить vvp и вводить 1, 2, 3, 5...).
// Конец ввода (Ctrl+D / закрытие pipe) завершает симуляцию.
// ============================================================================
`timescale 1ns/1ps
module tb_interactive;
    parameter FRAME_CYCLES = 300;

    reg        clk = 0, rst = 1;
    reg        a = 0, b = 0;
    reg  [1:0] dip = 0;
    wire [7:0] led;
    wire       halted;
    integer    code, v;
    integer    cycles = 0;
    reg [8*128-1:0] rom_file;

    soc_top dut (.clk(clk), .rst(rst), .btn_a(a), .btn_b(b),
                 .dip(dip), .led(led), .halted(halted));
    always #5 clk = ~clk;

    initial begin
        if (!$value$plusargs("ROM=%s", rom_file)) rom_file = "prog/gates.hex";
        #1 $readmemh(rom_file, dut.u_rom.mem);
        repeat (4) @(posedge clk); #1 rst = 0;
        $display("READY");
        $fflush;
        forever begin
            code = $fscanf(32'h8000_0000, "%h", v);    // блокирующее чтение stdin
            if (code != 1) begin
                $display("BYE");
                $finish;
            end
            a = v[0]; b = v[1]; dip = v[3:2];
            repeat (FRAME_CYCLES) @(posedge clk);
            cycles = cycles + FRAME_CYCLES;
            $display("STATE %0d %0d %0d %0d %0d", led[0], a, b, dip, cycles);
            $fflush;
        end
    end
endmodule
