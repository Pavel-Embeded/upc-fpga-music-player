`timescale 1ns/1ps

module student_music_top #(
    parameter integer CLK_HZ = 50000000,
    parameter integer DEBOUNCE_MS = 10,
    parameter [15:0] STUDENT0 = 16'h0323,
    parameter [15:0] STUDENT1 = 16'h0302,
    parameter [15:0] STUDENT2 = 16'h0308,
    parameter integer RGB_ACTIVE_LOW = 1
) (
    input wire clk,
    input wire reset_n,
    input wire [2:0] key_n,
    output wire [7:0] seg_n,
    output wire [3:0] digit_en,
    output wire [2:0] rgb,
    output wire beep
);
    wire rst_n;
    wire [2:0] press;
    wire restart = |press;
    reg [1:0] track;
    wire [15:0] digits = (track == 0) ? STUDENT0 :
                         (track == 1) ? STUDENT1 : STUDENT2;
    wire [4:0] note;
    wire gate;
    wire [5:0] step_index;
    wire loop_pulse;
    reset_sync u_reset (.clk(clk), .async_rst_n(reset_n), .rst_n(rst_n));
    genvar i;
    generate for (i=0; i<3; i=i+1) begin: keys
        key_filter #(.CLK_HZ(CLK_HZ), .DEBOUNCE_MS(DEBOUNCE_MS)) u_key (
            .clk(clk), .rst_n(rst_n), .key_n(key_n[i]), .press(press[i]));
    end endgenerate
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) track <= 0;
        // 同拍按下时，KEY1、KEY2、KEY3 按顺序优先。
        else if (press[0]) track <= 0;
        else if (press[1]) track <= 1;
        else if (press[2]) track <= 2;
    end
    music_player #(.CLK_HZ(CLK_HZ)) u_music (
        .clk(clk), .rst_n(rst_n), .restart(restart), .track(track),
        .note(note), .gate(gate), .step_index(step_index), .loop_pulse(loop_pulse));
    tone_generator #(.CLK_HZ(CLK_HZ)) u_tone (
        .clk(clk), .rst_n(rst_n), .restart(restart),
        .note(note), .gate(gate), .beep(beep));
    sevenseg_scan #(.CLK_HZ(CLK_HZ)) u_display (
        .clk(clk), .rst_n(rst_n), .restart(restart), .digits(digits),
        .seg_n(seg_n), .digit_en(digit_en));
    rgb_pitch #(.CLK_HZ(CLK_HZ), .ACTIVE_LOW(RGB_ACTIVE_LOW)) u_rgb (
        .clk(clk), .rst_n(rst_n), .track(track), .note(note), .gate(gate), .rgb(rgb));
endmodule
