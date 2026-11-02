`timescale 1ns/1ps

module tb_tone_generator;
    localparam integer CLK_HZ = 50000000;
    reg clk = 0;
    always #10 clk = ~clk;
    reg rst_n = 0;
    reg restart = 0;
    reg [4:0] note = 0;
    reg gate = 0;
    wire beep;
    integer code;

    tone_generator #(.CLK_HZ(CLK_HZ)) dut (
        .clk(clk), .rst_n(rst_n), .restart(restart),
        .note(note), .gate(gate), .beep(beep)
    );

    function integer frequency;
        input integer number;
        begin
            case (number)
                 1:frequency=262;   2:frequency=294;   3:frequency=330;
                 4:frequency=349;   5:frequency=392;   6:frequency=440;
                 7:frequency=494;   8:frequency=523;   9:frequency=587;
                10:frequency=659;  11:frequency=698;  12:frequency=784;
                13:frequency=880;  14:frequency=988;  15:frequency=1047;
                default:frequency=0;
            endcase
        end
    endfunction

    task tick;
        begin @(posedge clk); #1; end
    endtask

    task check_note;
        input integer number;
        integer hp, elapsed;
        begin
            hp = (CLK_HZ + frequency(number)) / (2 * frequency(number));
            @(negedge clk); note = number; gate = 1;
            tick();
            if (beep !== 0) $fatal(1, "A new note must start from zero phase");
            for (elapsed = 1; elapsed <= 6 * hp; elapsed = elapsed + 1) begin
                tick();
                if (beep !== ((elapsed / hp) % 2))
                    $fatal(1, "Note %0d has incorrect half-period at clock %0d", number, elapsed);
            end
        end
    endtask

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_tone_generator.vcd");
            $dumpvars(0, tb_tone_generator);
        end
        repeat (2) tick();
        if (beep !== 0) $fatal(1, "Reset must mute buzzer");
        @(negedge clk); rst_n = 1;
        for (code = 1; code <= 15; code = code + 1) check_note(code);
        @(negedge clk); gate = 0;
        repeat (100) begin
            tick();
            if (beep !== 0) $fatal(1, "Gate-off must stay silent");
        end
        @(negedge clk); gate = 1; note = 0;
        repeat (100) begin
            tick();
            if (beep !== 0) $fatal(1, "Rest must stay silent");
        end
        @(negedge clk); note = 31;
        repeat (100) begin
            tick();
            if (beep !== 0) $fatal(1, "Invalid note must stay silent");
        end
        @(negedge clk); note = 6;
        tick();
        wait (beep == 1);
        @(negedge clk); restart = 1;
        tick();
        if (beep !== 0) $fatal(1, "Restart must clear waveform phase");
        @(negedge clk); restart = 0;
        repeat (56817) tick();
        if (beep !== 0) $fatal(1, "Restart left residual divider time");
        tick();
        if (beep !== 1) $fatal(1, "Restart did not restart a full half-period");
        #2; rst_n = 0; #1;
        if (beep !== 0) $fatal(1, "Asynchronous reset must clear buzzer immediately");
        $display("PASS tb_tone_generator: all 15 note periods at 50 MHz, mute, invalid note, restart and reset");
        $finish;
    end

    initial begin
        #200000000;
        $fatal(1, "Timeout");
    end
endmodule
