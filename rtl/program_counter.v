module program_counter (
    input            clk,
    input            rst,
    input            halt,
    input            load,       // jump / taken branch
    input      [7:0] target,
    output reg [7:0] pc
);
    always @(posedge clk) begin
        if (rst)        pc <= 8'd0;
        else if (halt)  pc <= pc;
        else if (load)  pc <= target;
        else            pc <= pc + 8'd1;
    end
endmodule
