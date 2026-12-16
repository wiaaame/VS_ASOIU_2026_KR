`timescale 1ns/1ps
// ============================================================================
// program_counter.v - счётчик команд (8 бит -> 256 слов ROM)
// src: 0 = PC+1, 1 = PC+1+signed(off6) (ветвление), 2 = абсолютный адрес (JMP)
// ============================================================================
module program_counter (
    input            clk,
    input            rst,
    input            we,
    input      [1:0] src,
    input      [5:0] off,
    input      [7:0] jaddr,
    output reg [7:0] pc
);
    wire [7:0] off_se = {{2{off[5]}}, off};   // знаковое расширение 6 -> 8

    always @(posedge clk) begin
        if (rst)
            pc <= 8'h00;
        else if (we) begin
            case (src)
                2'd1:    pc <= pc + 8'd1 + off_se;
                2'd2:    pc <= jaddr;
                default: pc <= pc + 8'd1;
            endcase
        end
    end
endmodule
