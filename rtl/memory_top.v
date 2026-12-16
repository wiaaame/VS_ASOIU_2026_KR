// Memory_Top: Instruction ROM + Data RAM (0x00-0x7F) + MMIO (0x80-0xFF)
module memory_top #(parameter HEX_FILE = "sw/runner.hex") (
    input         clk,
    input         rst,
    input  [7:0]  imem_addr,
    output [15:0] instr,
    input  [7:0]  dmem_addr,
    input         dmem_we,
    input         dmem_re,
    input  [7:0]  dmem_wdata,
    output [7:0]  dmem_rdata,
    input         key_press,
    output [127:0] video_flat,
    output [7:0]  score,
    output        game_over,
    output        frame_strobe
);
    // ---- ROM ----
    reg [15:0] rom [0:255];
    reg [1023:0] hexname;
    integer k;
    initial begin
        for (k = 0; k < 256; k = k + 1) rom[k] = 16'h0000;
        if ($value$plusargs("HEX=%s", hexname)) $readmemh(hexname, rom);
        else                                    $readmemh(HEX_FILE, rom);
    end
    assign instr = rom[imem_addr];

    // ---- RAM ----
    reg [7:0] ram [0:127];
    wire is_mmio = dmem_addr[7];
    always @(posedge clk)
        if (dmem_we && !is_mmio) ram[dmem_addr[6:0]] <= dmem_wdata;

    // ---- MMIO ----
    wire [7:0] mmio_rdata;
    mmio mm (.clk(clk), .rst(rst), .sel(is_mmio), .we(dmem_we), .re(dmem_re),
             .addr(dmem_addr[6:0]), .wdata(dmem_wdata), .rdata(mmio_rdata),
             .key_press(key_press), .video_flat(video_flat), .score(score),
             .game_over(game_over), .frame_strobe(frame_strobe));

    assign dmem_rdata = is_mmio ? mmio_rdata : ram[dmem_addr[6:0]];
endmodule
