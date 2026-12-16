`timescale 1ns/1ps
// ============================================================================
// memory_top.v - память данных: RAM 128 x 8 (адреса 0x00..0x7F).
// Периферия (MMIO) для оценки 3 не требуется. Чтение вне RAM даёт 0.
// ============================================================================
module memory_top (
    input        clk,
    input        we,
    input  [7:0] addr,
    input  [7:0] wdata,
    output [7:0] rdata
);
    wire       sel_ram = ~addr[7];
    wire [7:0] ram_rdata;

    ram u_ram (.clk(clk), .we(we & sel_ram), .addr(addr[6:0]),
               .wdata(wdata), .rdata(ram_rdata));

    assign rdata = sel_ram ? ram_rdata : 8'h00;
endmodule
