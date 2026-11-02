`timescale 1ns/1ps
module tb_student_music_top;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset_n = 0;
    reg [2:0] key_n = 3'b111;
    wire [7:0] seg_n;
    wire [3:0] digit_en;
    wire [3:0] digit_en_physical;
    wire [3:0] digit_en_reference;
    assign digit_en = ~digit_en_physical;
    wire [2:0] rgb;
    wire beep;
    student_music_top #(.CLK_HZ(8000), .DEBOUNCE_MS(10)) dut (
        .clk(clk), .reset_n(reset_n), .key_n(key_n),
        .seg_n(seg_n), .digit_en(digit_en_physical), .rgb(rgb), .beep(beep));
    student_music_top #(.CLK_HZ(8000), .DEBOUNCE_MS(10), .DIGIT_ACTIVE_LOW(0)) reference (
        .clk(clk), .reset_n(reset_n), .key_n(key_n),
        .seg_n(), .digit_en(digit_en_reference), .rgb(), .beep());

    integer events = 0;
    integer seen_digits = 0;
    integer lit_samples = 0;
    integer base_events;
    reg [7:0] previous_seg = 8'hff;
    reg [3:0] previous_en = 0;
    reg previous_restart = 0;
    reg [3:0] expected_bcd;
    reg [7:0] expected_seg;
    reg [2:0] active_channels;
    reg [2:0] expected_channels;
    integer position;

    function automatic [7:0] decimal_segments(input [3:0] digit);
        case (digit)
            0:decimal_segments=8'hc0; 1:decimal_segments=8'hf9;
            2:decimal_segments=8'ha4; 3:decimal_segments=8'hb0;
            4:decimal_segments=8'h99; 5:decimal_segments=8'h92;
            6:decimal_segments=8'h82; 7:decimal_segments=8'hf8;
            8:decimal_segments=8'h80; 9:decimal_segments=8'h90;
            default:decimal_segments=8'hff;
        endcase
    endfunction

    task automatic cycles(input integer count);
        repeat (count) begin @(posedge clk); #2; end
    endtask

    task automatic release_keys;
        @(negedge clk); key_n = 3'b111;
        cycles(100);
    endtask

    task automatic select_keys(input [2:0] mask, input [1:0] expected_track,
                               input [15:0] expected_digits);
        integer prior_lit_samples;
        release_keys();
        base_events = events;
        @(negedge clk); key_n = ~mask;
        cycles(100);
        if (events != base_events + 1) $fatal(1,"FAIL debounced event count");
        if (dut.track !== expected_track || dut.digits !== expected_digits)
            $fatal(1,"FAIL selected student");
        if (dut.step_index !== 0 || dut.u_music.slot_count > 25)
            $fatal(1,"FAIL switch restarts music");
        prior_lit_samples = lit_samples;
        cycles(3000);
        if (events != base_events + 1) $fatal(1,"FAIL long press repeated");
        if (lit_samples == prior_lit_samples) $fatal(1,"FAIL selected student color stayed dark");
    endtask

    always @(posedge clk) begin
        #1;
        if (digit_en !== digit_en_reference) $fatal(1,"FAIL digit polarity profiles disagree");
        if (dut.restart) events = events + 1;
        if (dut.rst_n) begin
            if ($isunknown({seg_n,digit_en,rgb,beep})) $fatal(1,"FAIL unknown output");
            if (digit_en != 0 && (digit_en & (digit_en - 1)) != 0)
                $fatal(1,"FAIL multiple digit enables");
            if (seg_n != previous_seg && previous_en != 0 && !previous_restart)
                $fatal(1,"FAIL segment changes without blank interval");
            case (digit_en)
                4'b0001:position=0; 4'b0010:position=1;
                4'b0100:position=2; 4'b1000:position=3;
                default:position=-1;
            endcase
            if (position >= 0) begin
                seen_digits = seen_digits | (1 << position);
                case (position)
                    0:expected_bcd=dut.digits[15:12];
                    1:expected_bcd=dut.digits[11:8];
                    2:expected_bcd=dut.digits[7:4];
                    default:expected_bcd=dut.digits[3:0];
                endcase
                expected_seg = decimal_segments(expected_bcd);
                if (seg_n !== expected_seg) $fatal(1,"FAIL BCD display or digit order");
            end
            active_channels = ~rgb;
            expected_channels = (dut.track == 2) ? 3'b011 : (3'b001 << dut.track);
            if ((active_channels & ~expected_channels) != 0)
                $fatal(1,"FAIL wrong student color");
            if (active_channels != 0 && active_channels !== expected_channels)
                $fatal(1,"FAIL incomplete selected color");
            if (!dut.gate && rgb !== 3'b111) $fatal(1,"FAIL RGB during silence");
            if (active_channels != 0) lit_samples = lit_samples + 1;
        end
        previous_seg = seg_n;
        previous_en = digit_en;
        previous_restart = dut.restart;
    end

    initial begin
        cycles(3);
        @(negedge clk); reset_n = 1;
        cycles(100);
        if (dut.track !== 0 || dut.digits !== 16'h0323) $fatal(1,"FAIL reset student");
        if (seen_digits != 15) $fatal(1,"FAIL unscanned digit");
        base_events = events;
        repeat (5) begin
            @(negedge clk); key_n[1] = 0; cycles(15);
            @(negedge clk); key_n[1] = 1; cycles(15);
        end
        cycles(100);
        if (events != base_events || dut.track !== 0) $fatal(1,"FAIL bounce accepted");
        select_keys(3'b010, 1, 16'h0302);
        select_keys(3'b100, 2, 16'h0308);
        select_keys(3'b001, 0, 16'h0323);
        select_keys(3'b111, 0, 16'h0323);
        select_keys(3'b001, 0, 16'h0323);
        release_keys();
        cycles(1900);
        wait (!dut.gate); #1;
        if (rgb !== 3'b111) $fatal(1,"FAIL silent gap color");
        if (lit_samples == 0) $fatal(1,"FAIL no RGB PWM pulses");
        @(negedge clk); #2; reset_n = 0; #1;
        if (beep !== 0 || digit_en !== 0 || seg_n !== 8'hff || rgb !== 3'b111)
            $fatal(1,"FAIL asynchronous reset outputs");
        if (dut.track !== 0 || dut.step_index !== 0) $fatal(1,"FAIL reset state");
        cycles(3);
        @(negedge clk); reset_n = 1;
        @(posedge clk); #1;
        if (dut.rst_n !== 0) $fatal(1,"FAIL reset release first stage");
        @(posedge clk); #1;
        if (dut.rst_n !== 1) $fatal(1,"FAIL reset release second stage");
        cycles(30);
        $display("PASS tb_student_music_top: debounce, selection, scan, per-student RGB activity, restart, reset");
        $finish;
    end

    initial begin #1000000; $fatal(1,"FAIL timeout"); end
endmodule
