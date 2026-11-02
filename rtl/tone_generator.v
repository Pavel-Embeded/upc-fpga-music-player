`timescale 1ns/1ps

module tone_generator #(
    parameter integer CLK_HZ = 50000000
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       restart,
    input  wire [4:0] note,
    input  wire       gate,
    output reg        beep
);
    localparam integer COUNT_W = (CLK_HZ <= 2) ? 1 : $clog2(CLK_HZ);
    reg [COUNT_W-1:0] phase_count;
    reg [4:0] last_note;
    reg last_gate;
    reg [COUNT_W-1:0] half_period;

    function integer divider;
        input integer frequency;
        integer rounded;
        begin
            rounded = (CLK_HZ + frequency) / (2 * frequency);
            divider = (rounded < 1) ? 1 : rounded;
        end
    endfunction

    // 所有除数都是常数，综合后是查表和计数器。
    always @* begin
        case (note)
             1:half_period=divider(262);   2:half_period=divider(294);
             3:half_period=divider(330);   4:half_period=divider(349);
             5:half_period=divider(392);   6:half_period=divider(440);
             7:half_period=divider(494);   8:half_period=divider(523);
             9:half_period=divider(587);  10:half_period=divider(659);
            11:half_period=divider(698);  12:half_period=divider(784);
            13:half_period=divider(880);  14:half_period=divider(988);
            15:half_period=divider(1047);
            default:half_period=1;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase_count <= 0;
            beep <= 0;
            last_note <= 0;
            last_gate <= 0;
        end else begin
            last_note <= note;
            last_gate <= gate;
            if (restart || !gate || note == 0 || note > 15 ||
                note != last_note || gate != last_gate) begin
                phase_count <= 0;
                beep <= 0;
            end else if (phase_count == half_period - 1'b1) begin
                phase_count <= 0;
                beep <= ~beep;
            end else begin
                phase_count <= phase_count + 1'b1;
            end
        end
    end
endmodule
