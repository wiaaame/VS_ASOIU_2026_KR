// ============================================================================
// tb_gates.v - автоматическая проверка Logic Gate Emulator (вариант 15):
// перебор всех сочетаний A, B, DIP. Для ИНТЕРАКТИВНОЙ игры см. tb_interactive.v
// ============================================================================
`timescale 1ns/1ps
module tb_gates;
    reg        clk = 0, rst = 1;
    reg        a = 0, b = 0;
    reg  [1:0] dip = 0;
    wire [7:0] led;
    wire       halted;
    integer    errors = 0, n = 0;
    reg        exp;
    integer    i;

    soc_top dut (.clk(clk), .rst(rst), .btn_a(a), .btn_b(b),
                 .dip(dip), .led(led), .halted(halted));
    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/gates.vcd");
        $dumpvars(0, tb_gates);
        #1 $readmemh("prog/gates.hex", dut.u_rom.mem);
        repeat (3) @(posedge clk); #1 rst = 0;

        for (i = 0; i < 16; i = i + 1) begin
            {dip, b, a} = i[3:0];
            repeat (120) @(posedge clk);          // сихронизатор + несколько циклов опроса
            case (dip)
                2'd0: exp = a & b;
                2'd1: exp = a | b;
                2'd2: exp = a ^ b;
                default: exp = 1'b0;
            endcase
            n = n + 1;
            if (led !== {7'b0, exp}) begin
                errors = errors + 1;
                $display("FAIL: DIP=%b A=%b B=%b -> LED=%b (ожидалось %b)", dip, a, b, led, exp);
            end else
                $display("PASS: DIP=%b (%s) A=%b B=%b -> LED=%b", dip,
                         (dip==0)?"AND":(dip==1)?"OR ":(dip==2)?"XOR":"---", a, b, led[0]);
        end
        $display("------------------------------------------------");
        if (errors == 0) $display("ВСЕ ТЕСТЫ ПРОЙДЕНЫ: %0d/%0d", n, n);
        else             $display("ОШИБОК: %0d из %0d", errors, n);
        $finish;
    end
endmodule
