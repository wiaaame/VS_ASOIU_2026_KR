`timescale 1ns/1ps
// ============================================================================
// register_file.v - 8 регистров x 8 бит, 2 асинхронных порта чтения,
// 1 синхронный порт записи. R0 аппаратно равен 0 (запись игнорируется).
// Сброс - синхронный, активный уровень 1.
// ============================================================================
module register_file (
    input        clk,
    input        rst,
    input        we,
    input  [2:0] ra1,
    input  [2:0] ra2,
    input  [2:0] wa,
    input  [7:0] wd,
    output [7:0] rd1,
    output [7:0] rd2
);
    reg [7:0] regs [0:7];
    integer i;

    // отладочные выходы (Icarus не пишет массивы в VCD, поэтому дублируем регистры проводами)
    wire [7:0] r1 = regs[1], r2 = regs[2], r3 = regs[3], r4 = regs[4],
               r5 = regs[5], r6 = regs[6], r7 = regs[7];

    assign rd1 = (ra1 == 3'd0) ? 8'h00 : regs[ra1];
    assign rd2 = (ra2 == 3'd0) ? 8'h00 : regs[ra2];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 8; i = i + 1)
                regs[i] <= 8'h00;
        end else if (we && wa != 3'd0) begin
            regs[wa] <= wd;
        end
    end
endmodule
