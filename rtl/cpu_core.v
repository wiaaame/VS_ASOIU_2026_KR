`timescale 1ns/1ps
// ============================================================================
// cpu_core.v - процессорное ядро (тракт данных + управление)
// 8-битные данные, 16-битные команды, Гарвард (ROM команд отдельно от данных).
// ============================================================================
module cpu_core (
    input         clk,
    input         rst,
    // память команд
    output [7:0]  imem_addr,
    input  [15:0] imem_data,
    // шина данных (RAM + MMIO)
    output [7:0]  dmem_addr,
    output [7:0]  dmem_wdata,
    output        dmem_we,
    input  [7:0]  dmem_rdata,
    output        halted
);
    reg  [15:0] ir;
    wire [3:0]  opcode = ir[15:12];

    wire        ir_we, reg_we, pc_we, rp1_sel, eq;
    wire [1:0]  pc_src, alu_b_sel, rp2_sel, wb_sel;
    wire [3:0]  alu_op;

    // ---- регистр команд
    always @(posedge clk) begin
        if (rst)        ir <= 16'hE000;      // NOP
        else if (ir_we) ir <= imem_data;
    end

    // ---- управление
    control_unit u_cu (
        .clk(clk), .rst(rst), .opcode(opcode), .eq(eq),
        .ir_we(ir_we), .reg_we(reg_we), .mem_we(dmem_we), .pc_we(pc_we),
        .pc_src(pc_src), .alu_op(alu_op), .alu_b_sel(alu_b_sel),
        .rp1_sel(rp1_sel), .rp2_sel(rp2_sel), .wb_sel(wb_sel), .halted(halted)
    );

    // ---- PC
    program_counter u_pc (
        .clk(clk), .rst(rst), .we(pc_we), .src(pc_src),
        .off(ir[5:0]), .jaddr(ir[7:0]), .pc(imem_addr)
    );

    // ---- регистровый файл
    wire [2:0] ra1 = rp1_sel ? ir[11:9] : ir[8:6];
    reg  [2:0] ra2;
    always @* begin
        case (rp2_sel)
            2'd0:    ra2 = ir[5:3];
            2'd1:    ra2 = ir[11:9];
            default: ra2 = ir[8:6];
        endcase
    end

    wire [7:0] rd1, rd2, alu_y;
    reg  [7:0] alu_b, wb_data;

    always @* begin
        case (alu_b_sel)
            2'd0:    alu_b = rd2;
            2'd1:    alu_b = ir[7:0];            // imm8
            default: alu_b = {2'b00, ir[5:0]};   // imm6 (смещение адреса)
        endcase
    end

    always @* begin
        case (wb_sel)
            2'd0:    wb_data = alu_y;
            2'd1:    wb_data = dmem_rdata;
            default: wb_data = ir[7:0];          // LDI
        endcase
    end

    register_file u_rf (
        .clk(clk), .rst(rst), .we(reg_we),
        .ra1(ra1), .ra2(ra2), .wa(ir[11:9]), .wd(wb_data),
        .rd1(rd1), .rd2(rd2)
    );

    alu u_alu (.a(rd1), .b(alu_b), .op(alu_op), .y(alu_y));

    assign eq         = (rd1 == rd2);
    assign dmem_addr  = alu_y;     // rs + imm6
    assign dmem_wdata = rd2;       // для STORE: регистр из поля rd
endmodule
