`timescale 1ns/1ps

module tb_peripherals;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst_n = 0;
    reg async_rst_n = 0;
    wire synced_rst_n;
    reg key_n = 1;
    wire press;
    reg restart = 0;
    reg [15:0] digits = 0;
    wire [7:0] seg_n;
    wire [3:0] digit_en;
    reg [1:0] track = 0;
    reg [4:0] note = 0;
    reg gate = 0;
    wire [2:0] rgb_low, rgb_high;
    integer presses = 0;
    reg previous_press = 0;
    reg [7:0] previous_seg = 8'hff;
    reg [3:0] previous_en = 0;
    integer bcd, cycle, saw_digits, channel, on_count;
    integer low_duty, high_duty;

    reset_sync u_reset (.clk(clk), .async_rst_n(async_rst_n), .rst_n(synced_rst_n));
    key_filter #(.CLK_HZ(1000), .DEBOUNCE_MS(4)) u_key (
        .clk(clk), .rst_n(rst_n), .key_n(key_n), .press(press));
    sevenseg_scan #(.CLK_HZ(40000), .FRAME_HZ(1000)) u_display (
        .clk(clk), .rst_n(rst_n), .restart(restart), .digits(digits),
        .seg_n(seg_n), .digit_en(digit_en));
    rgb_pitch #(.CLK_HZ(256000), .ACTIVE_LOW(1)) u_rgb_low (
        .clk(clk), .rst_n(rst_n), .track(track), .note(note), .gate(gate), .rgb(rgb_low));
    rgb_pitch #(.CLK_HZ(256000), .ACTIVE_LOW(0)) u_rgb_high (
        .clk(clk), .rst_n(rst_n), .track(track), .note(note), .gate(gate), .rgb(rgb_high));

    task tick;
        begin @(posedge clk); #2; end
    endtask

    function [7:0] expected_segments;
        input integer digit;
        begin
            case (digit)
                0:expected_segments=8'hc0; 1:expected_segments=8'hf9;
                2:expected_segments=8'ha4; 3:expected_segments=8'hb0;
                4:expected_segments=8'h99; 5:expected_segments=8'h92;
                6:expected_segments=8'h82; 7:expected_segments=8'hf8;
                8:expected_segments=8'h80; 9:expected_segments=8'h90;
                default:expected_segments=8'hff;
            endcase
        end
    endfunction

    task check_pwm;
        input integer selected;
        input integer pitch;
        output integer count_on;
        integer n;
        begin
            @(negedge clk); track = selected; note = pitch; gate = 1;
            count_on = 0;
            for (n = 0; n < 256; n = n + 1) begin
                tick();
                if (rgb_low !== ~rgb_high) $fatal(1, "RGB polarity parameter failed");
                if ((rgb_high & ~(3'b001 << selected)) !== 0)
                    $fatal(1, "RGB enabled an unselected color");
                if (rgb_high[selected]) count_on = count_on + 1;
            end
            if (count_on != 32 + pitch * 8)
                $fatal(1, "RGB pitch %0d duty was %0d / 256", pitch, count_on);
        end
    endtask

    always @(posedge clk) begin
        #1;
        if (rst_n) begin
            if (press) presses = presses + 1;
            if (press && previous_press) $fatal(1, "Key press lasted more than one clock");
            if (!(digit_en == 0 || digit_en == 1 || digit_en == 2 ||
                  digit_en == 4 || digit_en == 8)) $fatal(1, "Digit enables are not one-hot");
            if (seg_n !== previous_seg && digit_en !== 0)
                $fatal(1, "Segments changed while a digit was enabled");
            if (previous_en != 0 && digit_en != 0 && previous_en != digit_en)
                $fatal(1, "Digit switched without a blank interval");
        end
        previous_press = press;
        previous_seg = seg_n;
        previous_en = digit_en;
    end

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_peripherals.vcd");
            $dumpvars(0, tb_peripherals);
        end
        repeat (2) tick();
        if (synced_rst_n !== 0 || digit_en !== 0 || seg_n !== 8'hff || rgb_low !== 3'b111)
            $fatal(1, "Reset outputs failed");
        @(negedge clk); async_rst_n = 1;
        tick();
        if (synced_rst_n !== 0) $fatal(1, "Reset released before two synchronizer clocks");
        tick();
        if (synced_rst_n !== 1) $fatal(1, "Reset did not release on the second clock");
        #1; async_rst_n = 0; #1;
        if (synced_rst_n !== 0) $fatal(1, "Reset assertion was not asynchronous");
        @(negedge clk); rst_n = 1;

        repeat (10) begin
            @(negedge clk); key_n = 0; tick();
            @(negedge clk); key_n = 1; tick();
        end
        repeat (10) tick();
        if (presses != 0) $fatal(1, "Key bounce triggered a selection");
        @(negedge clk); key_n = 0;
        repeat (40) tick();
        if (presses != 1) $fatal(1, "A long press must trigger once");
        @(negedge clk); key_n = 1;
        repeat (2) tick();
        @(negedge clk); key_n = 0;
        repeat (20) tick();
        if (presses != 1) $fatal(1, "Short release incorrectly rearmed the key");
        @(negedge clk); key_n = 1;
        repeat (8) tick();
        @(negedge clk); key_n = 0;
        repeat (8) tick();
        if (presses != 2) $fatal(1, "Stable release did not rearm the key");
        @(negedge clk); key_n = 1;

        for (bcd = 0; bcd < 16; bcd = bcd + 1) begin
            @(negedge clk); digits = {4{bcd[3:0]}}; restart = 1;
            tick();
            if (digit_en !== 0 || seg_n !== 8'hff) $fatal(1, "Display restart must blank");
            @(negedge clk); restart = 0;
            saw_digits = 0;
            for (cycle = 0; cycle < 40; cycle = cycle + 1) begin
                tick();
                if (digit_en != 0) begin
                    if (seg_n !== expected_segments(bcd))
                        $fatal(1, "BCD %0h decode failed", bcd);
                    saw_digits = saw_digits | digit_en;
                end
            end
            if (saw_digits != 15) $fatal(1, "Not all four display digits were scanned");
        end
        @(negedge clk); digits = 16'h0123; restart = 1;
        tick();
        @(negedge clk); restart = 0;
        repeat (40) begin
            tick();
            case (digit_en)
                1: if (seg_n !== expected_segments(0)) $fatal(1, "First digit order");
                2: if (seg_n !== expected_segments(1)) $fatal(1, "Second digit order");
                4: if (seg_n !== expected_segments(2)) $fatal(1, "Third digit order");
                8: if (seg_n !== expected_segments(3)) $fatal(1, "Fourth digit order");
            endcase
        end

        for (channel = 0; channel < 3; channel = channel + 1) begin
            check_pwm(channel, 1, low_duty);
            check_pwm(channel, 15, high_duty);
            if (high_duty <= low_duty) $fatal(1, "Brightness must increase with pitch");
        end
        @(negedge clk); note = 0;
        repeat (260) begin
            tick();
            if (rgb_low !== 7) $fatal(1, "Rest must extinguish RGB");
        end
        @(negedge clk); note = 8; gate = 0;
        repeat (260) begin
            tick();
            if (rgb_low !== 7) $fatal(1, "Gate-off must extinguish RGB");
        end
        @(negedge clk); gate = 1;
        tick();
        #1; rst_n = 0; #1;
        if (rgb_low !== 7 || digit_en !== 0 || seg_n !== 8'hff || press !== 0)
            $fatal(1, "Peripheral reset did not take effect immediately");
        $display("PASS tb_peripherals: reset synchronizer, key bounce/hold/rearm, all BCD codes, scan blanking and RGB PWM");
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "Timeout");
    end
endmodule
