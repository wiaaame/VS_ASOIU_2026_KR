// ALU: 8 bit. Includes custom instruction SPEED_ACCEL (hardware acceleration).
module alu (
    input  [3:0] op,
    input  [7:0] a,
    input  [7:0] b,
    output reg [7:0] y
);
    localparam ADD=4'd0, SUB=4'd1, AND_=4'd2, OR_=4'd3, XOR_=4'd4, NOT_=4'd5,
               PASSB=4'd6, SHL=4'd7, SHR=4'd8, SPEED=4'd9;

    // SPEED_ACCEL: delay = 200 - 4*score, saturated at 60 (min game-loop delay)
    wire [9:0] sc4   = {a, 2'b00};
    wire [7:0] speed = (sc4 >= 10'd140) ? 8'd60 : (8'd200 - sc4[7:0]);

    always @(*) begin
        case (op)
            ADD:   y = a + b;
            SUB:   y = a - b;
            AND_:  y = a & b;
            OR_:   y = a | b;
            XOR_:  y = a ^ b;
            NOT_:  y = ~a;
            PASSB: y = b;
            SHL:   y = {a[6:0], 1'b0};
            SHR:   y = {1'b0, a[7:1]};
            SPEED: y = speed;
            default: y = 8'd0;
        endcase
    end
endmodule
