`timescale 1ns/1ps

module music_player #(
    parameter integer CLK_HZ = 50000000
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       restart,
    input  wire [1:0] track,
    output reg  [4:0] note,
    output reg        gate,
    output reg  [5:0] step_index,
    output reg        loop_pulse
);
    localparam integer SLOT_CYCLES = CLK_HZ / 4;
    localparam integer GAP_CYCLES  = CLK_HZ / 50;
    localparam integer COUNT_W = (SLOT_CYCLES <= 1) ? 1 : $clog2(SLOT_CYCLES);
    reg [COUNT_W-1:0] slot_count;

    function [4:0] melody;
        input [1:0] song;
        input [5:0] index;
        begin
            melody = 0;
            case (song)
                2'd1: begin
                    case (index)
                         0:melody=6;   1:melody=8;   2:melody=10;  3:melody=9;
                         4:melody=8;   5:melody=6;   6:melody=5;   7:melody=0;
                         8:melody=6;   9:melody=7;  10:melody=8;  11:melody=10;
                        12:melody=9;  13:melody=8;  14:melody=7;  15:melody=0;
                        16:melody=5;  17:melody=6;  18:melody=8;  19:melody=9;
                        20:melody=10; 21:melody=12; 22:melody=10; 23:melody=9;
                        24:melody=8;  25:melody=6;  26:melody=5;  27:melody=3;
                        28:melody=5;  29:melody=6;  30:melody=7;  31:melody=0;
                        32:melody=8;  33:melody=10; 34:melody=9;  35:melody=7;
                        36:melody=6;  37:melody=5;  38:melody=6;  39:melody=0;
                        default:melody=0;
                    endcase
                end
                2'd2: begin
                    case (index)
                         0:melody=8;   1:melody=0;   2:melody=5;   3:melody=8;
                         4:melody=10;  5:melody=12;  6:melody=10;  7:melody=0;
                         8:melody=9;   9:melody=0;  10:melody=6;  11:melody=9;
                        12:melody=11; 13:melody=13; 14:melody=11; 15:melody=0;
                        16:melody=10; 17:melody=12; 18:melody=15; 19:melody=14;
                        20:melody=12; 21:melody=10; 22:melody=9;  23:melody=0;
                        24:melody=8;  25:melody=10; 26:melody=12; 27:melody=10;
                        28:melody=9;  29:melody=8;  30:melody=5;  31:melody=0;
                        32:melody=6;  33:melody=9;  34:melody=11; 35:melody=9;
                        36:melody=8;  37:melody=5;  38:melody=8;  39:melody=0;
                        default:melody=0;
                    endcase
                end
                default: begin
                    case (index)
                         0:melody=1;   1:melody=3;   2:melody=5;   3:melody=8;
                         4:melody=7;   5:melody=5;   6:melody=3;   7:melody=2;
                         8:melody=1;   9:melody=2;  10:melody=3;  11:melody=5;
                        12:melody=6;  13:melody=5;  14:melody=3;  15:melody=0;
                        16:melody=4;  17:melody=6;  18:melody=8;  19:melody=10;
                        20:melody=9;  21:melody=8;  22:melody=6;  23:melody=5;
                        24:melody=3;  25:melody=5;  26:melody=8;  27:melody=7;
                        28:melody=6;  29:melody=5;  30:melody=2;  31:melody=0;
                        32:melody=1;  33:melody=3;  34:melody=5;  35:melody=6;
                        36:melody=5;  37:melody=3;  38:melody=1;  39:melody=0;
                        default:melody=0;
                    endcase
                end
            endcase
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            slot_count <= 0;
            step_index <= 0;
            loop_pulse <= 0;
        end else begin
            loop_pulse <= 0;
            if (restart) begin
                slot_count <= 0;
                step_index <= 0;
            end else if (slot_count == SLOT_CYCLES - 1) begin
                slot_count <= 0;
                if (step_index == 39) begin
                    step_index <= 0;
                    loop_pulse <= 1;
                end else begin
                    step_index <= step_index + 1'b1;
                end
            end else begin
                slot_count <= slot_count + 1'b1;
            end
        end
    end

    // 槽长独立于音高，40槽始终占10秒；每槽末尾留20ms断音。
    always @* begin
        note = 0;
        gate = 0;
        if (rst_n) begin
            note = melody(track, step_index);
            gate = (note != 0) && (slot_count < SLOT_CYCLES - GAP_CYCLES);
        end
    end
endmodule
