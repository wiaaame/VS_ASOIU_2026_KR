`timescale 1ns/1ps
// ============================================================================
// mmio.v - периферия, отображённая в память (адреса 0xF0..0xF3)
//   0xF0  BTN_A  (R)   бит0 - кнопка A
//   0xF1  BTN_B  (R)   бит0 - кнопка B
//   0xF2  DIP    (R)   биты[1:0] - выбор операции (00 AND, 01 OR, 10 XOR)
//   0xF3  LED    (R/W) бит0 - светодиод результата
// Внешние входы проходят через 2-триггерный синхронизатор.
// ============================================================================
module mmio (
    input            clk,
    input            rst,
    input            we,
    input      [3:0] reg_sel,
    input      [7:0] wdata,
    output reg [7:0] rdata,
    input            btn_a,
    input            btn_b,
    input      [1:0] dip,
    output reg [7:0] led
);
    reg [3:0] sync1, sync2;
    always @(posedge clk) begin
        if (rst) begin
            sync1 <= 4'd0;
            sync2 <= 4'd0;
        end else begin
            sync1 <= {dip, btn_b, btn_a};
            sync2 <= sync1;
        end
    end

    always @(posedge clk) begin
        if (rst)
            led <= 8'h00;
        else if (we && reg_sel == 4'h3)
            led <= wdata;
    end

    always @* begin
        case (reg_sel)
            4'h0:    rdata = {7'b0, sync2[0]};
            4'h1:    rdata = {7'b0, sync2[1]};
            4'h2:    rdata = {6'b0, sync2[3:2]};
            4'h3:    rdata = led;
            default: rdata = 8'h00;
        endcase
    end
endmodule
