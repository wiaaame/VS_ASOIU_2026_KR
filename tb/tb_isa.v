`timescale 1ns/1ps
// Автоматический тест ISA (без игры): запуск sw/test_isa.hex и проверка RAM
module tb_isa;
    reg clk = 0, rst = 1;
    wire [127:0] vf; wire [7:0] sc; wire go, fs, halted;
    soc_top #(.HEX_FILE("sw/test_isa.hex")) dut (.clk(clk), .rst(rst), .key_press(1'b0),
        .video_flat(vf), .score(sc), .game_over(go), .frame_strobe(fs), .halted(halted));
    always #5 clk = ~clk;

    integer errors = 0;
    task check(input integer addr, input [7:0] exp);
        begin
            if (dut.mem.ram[addr] !== exp) begin
                $display("FAIL mem[%0d] = %h, expected %h", addr, dut.mem.ram[addr], exp);
                errors = errors + 1;
            end else $display("ok   mem[%0d] = %h", addr, exp);
        end
    endtask

    initial begin
        $dumpfile("build/isa.vcd"); $dumpvars(0, tb_isa);
        repeat (3) @(posedge clk); rst = 0;
        wait (halted); repeat (2) @(posedge clk);
        check(1, 8'd55);  check(2, 8'd200); check(3, 8'd160); check(4, 8'd60);
        check(5, 8'h82);  check(6, 8'h41);  check(7, 8'hFF);  check(8, 8'hF0);
        check(9, 8'h0F);  check(10, 8'hF0); check(11, 8'd55);
        if (errors == 0) $display("ISA TEST: PASS"); else $display("ISA TEST: FAIL (%0d)", errors);
        $finish;
    end
    initial begin #1000000; $display("TIMEOUT"); $finish; end
endmodule
