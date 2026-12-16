// MMIO (data addresses 0x80..0xFF, low 7 bits used)
//  0x80-0x8F VIDEO[0..15]  RW  1x16 LED row; cell: 0 off,1 cactus,2 dino,3 dino jump,5 dead
//  0x90      SCORE         RW
//  0x91      KEY           R   bit0=jump latched; reading clears the latch
//  0x92      GAME_OVER     RW
//  0x93      FRAME_SYNC    W   any write = frame is ready (bridge reads display)
module mmio (
    input         clk,
    input         rst,
    input         sel,
    input         we,
    input         re,
    input  [6:0]  addr,
    input  [7:0]  wdata,
    output reg [7:0] rdata,
    input         key_press,          // from testbench bridge
    output [127:0] video_flat,
    output reg [7:0] score,
    output reg    game_over,
    output reg    frame_strobe
);
    reg [7:0] video [0:15];
    reg       key_latch;
    integer i;
    genvar g;
    generate for (g = 0; g < 16; g = g + 1) begin : vf
        assign video_flat[g*8 +: 8] = video[g];
    end endgenerate

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) video[i] <= 8'd0;
            score <= 8'd0; game_over <= 1'b0; key_latch <= 1'b0; frame_strobe <= 1'b0;
        end else begin
            frame_strobe <= sel & we & (addr == 7'h13);
            if (sel & we) begin
                if (addr < 7'h10)       video[addr[3:0]] <= wdata;
                else if (addr == 7'h10) score     <= wdata;
                else if (addr == 7'h12) game_over <= wdata[0];
            end
            if (key_press)                                   key_latch <= 1'b1;
            else if (sel & re & (addr == 7'h11))             key_latch <= 1'b0;
        end
    end

    always @(*) begin
        if (addr < 7'h10)       rdata = video[addr[3:0]];
        else if (addr == 7'h10) rdata = score;
        else if (addr == 7'h11) rdata = {7'd0, key_latch};
        else if (addr == 7'h12) rdata = {7'd0, game_over};
        else                    rdata = 8'd0;
    end
endmodule
