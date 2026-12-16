`timescale 1ns/1ps
// ============================================================================
// soc_top.v - верхний уровень SoC: CPU + ROM + RAM
// ============================================================================
module soc_top (
    input  clk,
    input  rst,      // синхронный сброс, активный уровень 1
    output halted
);
    wire [7:0]  imem_addr, dmem_addr, dmem_wdata, dmem_rdata;
    wire [15:0] imem_data;
    wire        dmem_we;

    cpu_core u_cpu (
        .clk(clk), .rst(rst),
        .imem_addr(imem_addr), .imem_data(imem_data),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata),
        .dmem_we(dmem_we), .dmem_rdata(dmem_rdata), .halted(halted)
    );
    rom u_rom (.addr(imem_addr), .data(imem_data));
    memory_top u_mem (.clk(clk), .we(dmem_we), .addr(dmem_addr),
                      .wdata(dmem_wdata), .rdata(dmem_rdata));
endmodule
