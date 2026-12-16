// 8 x 8-bit registers, R0 hardwired to 0, synchronous reset, 2 async read ports.
module register_file (
    input        clk,
    input        rst,
    input        we,
    input  [2:0] waddr,
    input  [7:0] wdata,
    input  [2:0] raddr_a,
    input  [2:0] raddr_b,
    output [7:0] rdata_a,
    output [7:0] rdata_b
);
    reg [7:0] r [1:7];
    integer i;
    always @(posedge clk) begin
        if (rst) begin
            for (i = 1; i < 8; i = i + 1) r[i] <= 8'd0;
        end else if (we && waddr != 3'd0) begin
            r[waddr] <= wdata;
        end
    end
    assign rdata_a = (raddr_a == 3'd0) ? 8'd0 : r[raddr_a];
    assign rdata_b = (raddr_b == 3'd0) ? 8'd0 : r[raddr_b];
endmodule
