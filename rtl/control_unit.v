// Combinational control unit (single-cycle decode).
// Format:  [15:12]=op [11:9]=rd/ra [8:6]=rs/rb [5:3]=rt [5:0]=off6 [7:0]=imm8
module control_unit (
    input      [3:0] op,
    input      [2:0] func,
    output reg       reg_we,
    output reg       wb_mem,       // write-back from data memory
    output reg       alu_src_imm,
    output reg       imm_off6,     // 0: imm8, 1: sign-extended off6
    output reg [3:0] alu_op,
    output reg       sel_a_rd,     // ALU A port reads instr[11:9]
    output reg       sel_b_rd,     // B port reads instr[11:9]
    output reg       mem_we,
    output reg       mem_re,
    output reg       jump,
    output reg       beq,
    output reg       bne,
    output reg       halt
);
    always @(*) begin
        reg_we=0; wb_mem=0; alu_src_imm=0; imm_off6=0; alu_op=4'd0;
        sel_a_rd=0; sel_b_rd=0; mem_we=0; mem_re=0; jump=0; beq=0; bne=0; halt=0;
        case (op)
            4'h0: ;                                              // NOP
            4'h1: begin reg_we=1; alu_op=4'd0; end               // ADD
            4'h2: begin reg_we=1; alu_op=4'd1; end               // SUB
            4'h3: begin reg_we=1; alu_op=4'd2; end               // AND
            4'h4: begin reg_we=1; alu_op=4'd3; end               // OR
            4'h5: begin reg_we=1; alu_op=4'd4; end               // XOR
            4'h6: begin reg_we=1; alu_op=4'd5; end               // NOT
            4'h7: begin reg_we=1; alu_op=4'd6; alu_src_imm=1; end            // LDI
            4'h8: begin reg_we=1; alu_op=4'd0; alu_src_imm=1; sel_a_rd=1; end // ADDI
            4'h9: begin reg_we=1; wb_mem=1; mem_re=1; alu_op=4'd0;
                        alu_src_imm=1; imm_off6=1; end                        // LD
            4'hA: begin mem_we=1; alu_op=4'd0; alu_src_imm=1; imm_off6=1;
                        sel_b_rd=1; end                                       // ST
            4'hB: jump=1;                                                     // JMP
            4'hC: begin beq=1; sel_b_rd=1; end                                // BEQ
            4'hD: begin bne=1; sel_b_rd=1; end                                // BNE
            4'hE: begin reg_we=1; alu_op=4'd9; end                            // SPEED_ACCEL
            4'hF: case (func)
                    3'd0: begin reg_we=1; alu_op=4'd7; end                    // SHL
                    3'd1: begin reg_we=1; alu_op=4'd8; end                    // SHR
                    3'd7: halt=1;                                             // HALT
                    default: ;
                  endcase
        endcase
    end
endmodule
