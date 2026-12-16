`timescale 1ns/1ps
// ============================================================================
// ram.v - память данных 128 x 8 (адреса 0x00..0x7F), синхронная запись,
// асинхронное чтение.
// ============================================================================
module ram (
    input        clk,
    input        we,
    input  [6:0] addr,
    input  [7:0] wdata,
    output [7:0] rdata
);
    reg [7:0] mem [0:127];
    integer i;
    initial for (i = 0; i < 128; i = i + 1) mem[i] = 8'h00;

    always @(posedge clk)
        if (we) mem[addr] <= wdata;

    // отладочные выходы для GTKWave: первые 4 ячейки
    wire [7:0] m0 = mem[0], m1 = mem[1], m2 = mem[2], m3 = mem[3];

    assign rdata = mem[addr];
endmodule
