`timescale 1ns/1ps
// ============================================================================
// alu.v - арифметико-логическое устройство (8 бит, чисто комбинационное)
// Коды операций совпадают с OpCode команд R-типа (ADD..SLT).
// ============================================================================
module alu (
    input      [7:0] a,
    input      [7:0] b,
    input      [3:0] op,
    output reg [7:0] y
);
    localparam ALU_ADD = 4'd0;
    localparam ALU_SUB = 4'd1;
    localparam ALU_AND = 4'd2;
    localparam ALU_OR  = 4'd3;
    localparam ALU_XOR = 4'd4;
    localparam ALU_NOT = 4'd5;
    localparam ALU_SLT = 4'd6;   // y = (a < b) беззнаково

    always @* begin
        case (op)
            ALU_ADD: y = a + b;
            ALU_SUB: y = a - b;
            ALU_AND: y = a & b;
            ALU_OR : y = a | b;
            ALU_XOR: y = a ^ b;
            ALU_NOT: y = ~a;
            ALU_SLT: y = (a < b) ? 8'd1 : 8'd0;
            default: y = 8'h00;
        endcase
    end
endmodule
