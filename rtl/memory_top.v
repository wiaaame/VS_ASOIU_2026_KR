`timescale 1ns/1ps
// ============================================================================
// memory_top.v - шина данных: дешифратор адреса + RAM + MMIO
//   0x00..0x7F  Data RAM
//   0x80..0xEF  не используется (читается как 0)
//   0xF0..0xFF  MMIO
// ============================================================================
module memory_top (
    input        clk,
    input        rst,
    input        we,
    input  [7:0] addr,
    input  [7:0] wdata,
    output [7:0] rdata,
    input        btn_a,
    input        btn_b,
    input  [1:0] dip,
    output [7:0] led
);
    wire sel_mmio = (addr[7:4] == 4'hF);
    wire sel_ram  = ~addr[7];
    wire [7:0] ram_rdata, mmio_rdata;

    ram u_ram (
        .clk(clk), .we(we & sel_ram), .addr(addr[6:0]),
        .wdata(wdata), .rdata(ram_rdata)
    );

    mmio u_mmio (
        .clk(clk), .rst(rst), .we(we & sel_mmio), .reg_sel(addr[3:0]),
        .wdata(wdata), .rdata(mmio_rdata),
        .btn_a(btn_a), .btn_b(btn_b), .dip(dip), .led(led)
    );

    assign rdata = sel_mmio ? mmio_rdata :
                   sel_ram  ? ram_rdata  : 8'h00;
endmodule
