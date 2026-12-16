// ============================================================================
// tb_lcm.v - автоматический тестбенч, вариант 8 (НОК), оценка 3.
// Код ROM : prog/lcm_machine.mem (написан вручную, $readmemb)
// Данные  : prog/lcm_ram.mem ($readmemb) -> RAM; результат в RAM[0x02], флаг RAM[0x03]
// ============================================================================
`timescale 1ns/1ps
module tb_lcm;
    reg        clk = 0, rst = 1;
    wire       halted;
    integer    errors = 0, tests = 0;

    soc_top dut (.clk(clk), .rst(rst), .halted(halted));

    always #5 clk = ~clk;                         // 100 МГц

    task run_case(input [7:0] a, input [7:0] b,
                  input [7:0] exp_lcm, input [7:0] exp_err);
        integer t;
        begin
            dut.u_mem.u_ram.mem[0] = a;
            dut.u_mem.u_ram.mem[1] = b;
            dut.u_mem.u_ram.mem[2] = 8'hFF;       // «мусор» - должен быть перезаписан
            dut.u_mem.u_ram.mem[3] = 8'hFF;
            rst = 1; repeat (3) @(posedge clk); #1 rst = 0;
            t = 0;
            while (!halted && t < 20000) begin @(posedge clk); t = t + 1; end
            tests = tests + 1;
            if (!halted || dut.u_mem.u_ram.mem[2] !== exp_lcm ||
                           dut.u_mem.u_ram.mem[3] !== exp_err) begin
                errors = errors + 1;
                $display("FAIL: LCM(%0d,%0d) = %0d, err=%0d (ожидалось %0d, err=%0d), halted=%b",
                         a, b, dut.u_mem.u_ram.mem[2], dut.u_mem.u_ram.mem[3],
                         exp_lcm, exp_err, halted);
            end else
                $display("PASS: LCM(%3d,%3d) = %3d  err=%0d  (%0d тактов)",
                         a, b, dut.u_mem.u_ram.mem[2], dut.u_mem.u_ram.mem[3], t);
        end
    endtask

    initial begin
        $dumpfile("build/lcm.vcd");
        $dumpvars(0, tb_lcm);
        #1;
        $readmemb("prog/lcm_machine.mem", dut.u_rom.mem);      // машинный код (вручную)
        $readmemb("prog/lcm_ram.mem", dut.u_mem.u_ram.mem, 0, 3);   // A=12, B=18
        $display("RAM до запуска: A=%0d B=%0d", dut.u_mem.u_ram.mem[0], dut.u_mem.u_ram.mem[1]);

        repeat (3) @(posedge clk); #1 rst = 0;
        begin : first_run
            integer t, x, y, g, ea, ee;
            t = 0;
            while (!halted && t < 20000) begin @(posedge clk); t = t + 1; end
            tests = tests + 1;
            // эталон считается в тестбенче независимо от процессора (алгоритм Евклида)
            x = dut.u_mem.u_ram.mem[0]; y = dut.u_mem.u_ram.mem[1];
            if (x == 0 || y == 0) begin ea = 0; ee = 0; end
            else begin
                g = x; t = y;
                while (t != 0) begin ea = g % t; g = t; t = ea; end
                ea = (x * y) / g; ee = 0;
                if (ea > 255) begin ea = 0; ee = 1; end
            end
            $display("РЕЗУЛЬТАТ ПРОЦЕССОРА: НОК(%0d, %0d) = %0d, флаг ошибки = %0d",
                     x, y, dut.u_mem.u_ram.mem[2], dut.u_mem.u_ram.mem[3]);
            if (dut.u_mem.u_ram.mem[2] !== ea[7:0] || dut.u_mem.u_ram.mem[3] !== ee[7:0]) begin
                errors = errors + 1;
                $display("FAIL: ожидалось НОК = %0d, флаг = %0d", ea, ee);
            end else
                $display("PASS: совпало с эталоном (данные из lcm_ram.mem)");
        end

        //        A    B   НОК  ошибка
        run_case(  4,   6,  12, 0);
        run_case(  7,   5,  35, 0);
        run_case( 21,   6,  42, 0);
        run_case( 10,  10,  10, 0);
        run_case(  1,  17,  17, 0);
        run_case( 15,  17, 255, 0);    // граница: ровно 255
        run_case(255,   1, 255, 0);
        run_case(  0,   5,   0, 0);    // нулевой аргумент
        run_case(  5,   0,   0, 0);
        run_case( 16,  17,   0, 1);    // 272 > 255 -> переполнение
        run_case(200,   3,   0, 1);    // 600 > 255 -> переполнение

        $display("------------------------------------------------");
        if (errors == 0) $display("ВСЕ ТЕСТЫ ПРОЙДЕНЫ: %0d/%0d", tests, tests);
        else             $display("ОШИБОК: %0d из %0d", errors, tests);
        $finish;
    end
endmodule
