`timescale 1ns/1ps
// ============================================================================
// control_unit.v - устройство управления (конечный автомат)
//   S_FETCH : IR <= ROM[PC]
//   S_EXEC  : выполнение команды (запись в регистр / RAM / обновление PC)
//   S_HALT  : останов после команды HALT
// Выходы - функция состояния и OpCode (автомат Мили/Мура-смешанный,
// все выходы заданы значениями по умолчанию -> защёлок (latch) нет).
// ============================================================================
module control_unit (
    input            clk,
    input            rst,
    input      [3:0] opcode,
    input            eq,          // rd1 == rd2 (для BEQ/BNE)
    output reg       ir_we,
    output reg       reg_we,
    output reg       mem_we,
    output reg       pc_we,
    output reg [1:0] pc_src,      // 0:+1  1:ветвление  2:JMP
    output reg [3:0] alu_op,
    output reg [1:0] alu_b_sel,   // 0:регистр  1:imm8  2:imm6
    output reg       rp1_sel,     // 0:IR[8:6]  1:IR[11:9]
    output reg [1:0] rp2_sel,     // 0:IR[5:3]  1:IR[11:9]  2:IR[8:6]
    output reg [1:0] wb_sel,      // 0:ALU  1:данные памяти  2:imm8
    output reg       halted
);
    // OpCode
    localparam OP_ADD  = 4'h0, OP_SUB = 4'h1, OP_AND = 4'h2, OP_OR  = 4'h3,
               OP_XOR  = 4'h4, OP_NOT = 4'h5, OP_SLT = 4'h6, OP_LDI = 4'h7,
               OP_ADDI = 4'h8, OP_LOAD= 4'h9, OP_STORE=4'hA, OP_BEQ = 4'hB,
               OP_BNE  = 4'hC, OP_JMP = 4'hD, OP_NOP = 4'hE, OP_HALT= 4'hF;
    // Состояния
    localparam S_FETCH = 2'd0, S_EXEC = 2'd1, S_HALT = 2'd2;

    reg [1:0] state, next_state;

    always @(posedge clk) begin
        if (rst) state <= S_FETCH;
        else     state <= next_state;
    end

    always @* begin
        // значения по умолчанию
        ir_we = 1'b0;  reg_we = 1'b0;  mem_we = 1'b0;  pc_we = 1'b0;
        pc_src = 2'd0; alu_op = 4'd0;  alu_b_sel = 2'd0;
        rp1_sel = 1'b0; rp2_sel = 2'd0; wb_sel = 2'd0; halted = 1'b0;
        next_state = state;

        case (state)
            S_FETCH: begin
                ir_we      = 1'b1;
                next_state = S_EXEC;
            end

            S_EXEC: begin
                next_state = S_FETCH;
                case (opcode)
                    OP_ADD, OP_SUB, OP_AND, OP_OR, OP_XOR, OP_NOT, OP_SLT: begin
                        alu_op = opcode;
                        reg_we = 1'b1;
                        pc_we  = 1'b1;
                    end
                    OP_LDI: begin
                        wb_sel = 2'd2;
                        reg_we = 1'b1;
                        pc_we  = 1'b1;
                    end
                    OP_ADDI: begin
                        rp1_sel   = 1'b1;
                        alu_b_sel = 2'd1;
                        reg_we    = 1'b1;
                        pc_we     = 1'b1;
                    end
                    OP_LOAD: begin
                        alu_b_sel = 2'd2;
                        wb_sel    = 2'd1;
                        reg_we    = 1'b1;
                        pc_we     = 1'b1;
                    end
                    OP_STORE: begin
                        alu_b_sel = 2'd2;
                        rp2_sel   = 2'd1;
                        mem_we    = 1'b1;
                        pc_we     = 1'b1;
                    end
                    OP_BEQ: begin
                        rp1_sel = 1'b1;
                        rp2_sel = 2'd2;
                        pc_we   = 1'b1;
                        pc_src  = eq ? 2'd1 : 2'd0;
                    end
                    OP_BNE: begin
                        rp1_sel = 1'b1;
                        rp2_sel = 2'd2;
                        pc_we   = 1'b1;
                        pc_src  = eq ? 2'd0 : 2'd1;
                    end
                    OP_JMP: begin
                        pc_we  = 1'b1;
                        pc_src = 2'd2;
                    end
                    OP_HALT: begin
                        next_state = S_HALT;
                    end
                    default: begin           // NOP и неизвестные коды
                        pc_we = 1'b1;
                    end
                endcase
            end

            S_HALT: begin
                halted     = 1'b1;
                next_state = S_HALT;
            end

            default: next_state = S_FETCH;
        endcase
    end
endmodule
