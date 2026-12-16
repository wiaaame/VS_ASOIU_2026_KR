module soc_top #(parameter HEX_FILE = "sw/runner.hex") (
    input          clk,
    input          rst,
    input          key_press,
    output [127:0] video_flat,
    output [7:0]   score,
    output         game_over,
    output         frame_strobe,
    output         halted
);
    wire [7:0]  imem_addr, dmem_addr, dmem_wdata, dmem_rdata;
    wire [15:0] instr;
    wire        dmem_we, dmem_re;

    cpu_core cpu (.clk(clk), .rst(rst), .imem_addr(imem_addr), .instr(instr),
                  .dmem_addr(dmem_addr), .dmem_we(dmem_we), .dmem_re(dmem_re),
                  .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata), .halted(halted));

    memory_top #(.HEX_FILE(HEX_FILE)) mem (.clk(clk), .rst(rst), .imem_addr(imem_addr),
                  .instr(instr), .dmem_addr(dmem_addr), .dmem_we(dmem_we), .dmem_re(dmem_re),
                  .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata), .key_press(key_press),
                  .video_flat(video_flat), .score(score), .game_over(game_over),
                  .frame_strobe(frame_strobe));
endmodule
