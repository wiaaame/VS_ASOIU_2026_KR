`timescale 1ns/1ps
// Интерактивный мост (Testbench Bridge).
//  * На каждый «кадр» (запись в 0x93) печатает строку:  F <циклов_с_прошлого_кадра> <score> <over> <16 hex-ячеек>
//  * затем БЛОКИРУЕТСЯ на чтении stdin: 'J' = кнопка прыжка, '.' = ничего, 'Q' = выход.
//  Питон-скрипт tools/play.py читает клавиатуру ПК, рисует экран и отвечает.
//  Режим +BOT (+FRAMES=N): бот сам играет, симуляция проверяет работу игры без человека.
module tb_runner;
    reg clk = 0, rst = 1, key_press = 0;
    wire [127:0] vf; wire [7:0] score; wire over, fs, halted;
    soc_top dut (.clk(clk), .rst(rst), .key_press(key_press), .video_flat(vf),
                 .score(score), .game_over(over), .frame_strobe(fs), .halted(halted));
    always #5 clk = ~clk;

    integer cycles = 0, last = 0, c, i, frames = 0, nframes = 2000, deaths = 0, maxscore = 0, mindelay = 255;
    reg bot = 0;

    always @(posedge clk) cycles <= cycles + 1;

    always @(posedge clk) begin
        key_press <= 1'b0;
        if (!rst && fs) begin
            frames = frames + 1;
            if (score > maxscore) maxscore = score;
            if (bot) begin
                if (over) deaths = deaths + 1;
                if (frames > 1 && cycles - last < mindelay) mindelay = cycles - last;
                // бот: прыгать, когда кактус в ячейке 5 (окно прыжка = 5 кадров)
                if (over || vf[5*8 +: 4] == 4'd1) key_press <= 1'b1;
                if (frames >= nframes) begin
                    $display("BOT: frames=%0d score=%0d deaths=%0d shortest_frame=%0d cycles",
                             frames, maxscore, deaths, mindelay);
                    if (deaths == 0 && maxscore >= 40) $display("GAME TEST: PASS");
                    else                               $display("GAME TEST: FAIL");
                    $finish;
                end
            end else begin
                $write("F %0d %0d %0d ", cycles - last, score, over);
                for (i = 0; i < 16; i = i + 1) $write("%h", vf[i*8 +: 4]);
                $write("\n"); $fflush();
                c = $fgetc(32'h8000_0000);       // блокирующее чтение stdin
                while (c == 10 || c == 13) c = $fgetc(32'h8000_0000);  // пропуск перевода строки
                if (c == -1 || c == "Q") $finish;
                if (c == "J") key_press <= 1'b1;
            end
            last = cycles;
        end
    end

    initial begin
        if ($test$plusargs("BOT")) bot = 1;
        if ($value$plusargs("FRAMES=%d", nframes)) ;
        if (bot) begin $dumpfile("build/runner.vcd"); $dumpvars(0, tb_runner); end
        repeat (3) @(posedge clk); rst <= 0;
    end
endmodule
