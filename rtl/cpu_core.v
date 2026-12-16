module cpu_core (
    input         clk,
    input         rst,
    // instruction memory
    output [7:0]  imem_addr,
    input  [15:0] instr,
    // data bus
    output [7:0]  dmem_addr,
    output        dmem_we,
    output        dmem_re,
    output [7:0]  dmem_wdata,
    input  [7:0]  dmem_rdata,
    output        halted
);
    wire [3:0] op   = instr[15:12];
    wire [2:0] rd   = instr[11:9];
    wire [2:0] rs   = instr[8:6];
    wire [2:0] rt   = instr[5:3];
    wire [2:0] func = instr[2:0];

    wire reg_we, wb_mem, alu_src_imm, imm_off6, sel_a_rd, sel_b_rd;
    wire mem_we, mem_re, jump, beq, bne, halt;
    wire [3:0] alu_op;

    control_unit cu (.op(op), .func(func), .reg_we(reg_we), .wb_mem(wb_mem),
        .alu_src_imm(alu_src_imm), .imm_off6(imm_off6), .alu_op(alu_op),
        .sel_a_rd(sel_a_rd), .sel_b_rd(sel_b_rd), .mem_we(mem_we), .mem_re(mem_re),
        .jump(jump), .beq(beq), .bne(bne), .halt(halt));

    wire [7:0] ra, rb;
    wire [7:0] alu_y;
    wire [7:0] imm = imm_off6 ? {{2{instr[5]}}, instr[5:0]} : instr[7:0];
    wire [7:0] wdata = wb_mem ? dmem_rdata : alu_y;

    register_file rf (.clk(clk), .rst(rst), .we(reg_we), .waddr(rd), .wdata(wdata),
        .raddr_a(sel_a_rd ? rd : rs), .raddr_b(sel_b_rd ? rd : rt),
        .rdata_a(ra), .rdata_b(rb));

    alu u_alu (.op(alu_op), .a(ra), .b(alu_src_imm ? imm : rb), .y(alu_y));

    // data bus
    assign dmem_addr  = alu_y;
    assign dmem_we    = mem_we;
    assign dmem_re    = mem_re;
    assign dmem_wdata = rb;

    // branch / jump
    wire equal = (ra == rb);
    wire take  = jump | (beq & equal) | (bne & ~equal);
    wire [7:0] target = jump ? instr[7:0] : (imem_addr + 8'd1 + {{2{instr[5]}}, instr[5:0]});

    program_counter pc_i (.clk(clk), .rst(rst), .halt(halt), .load(take),
                          .target(target), .pc(imem_addr));
    assign halted = halt;
endmodule
