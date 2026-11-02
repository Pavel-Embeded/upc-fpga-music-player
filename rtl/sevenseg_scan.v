`timescale 1ns/1ps

module sevenseg_scan #(
    parameter integer CLK_HZ = 50000000,
    parameter integer FRAME_HZ = 1000
) (
    input wire clk,
    input wire rst_n,
    input wire restart,
    input wire [15:0] digits,
    output reg [7:0] seg_n,
    output reg [3:0] digit_en
);
    localparam integer SLOT_CYCLES = (CLK_HZ / (4 * FRAME_HZ) >= 3) ?
                                    CLK_HZ / (4 * FRAME_HZ) : 3;
    localparam integer COUNT_W = $clog2(SLOT_CYCLES);
    reg [COUNT_W-1:0] count;
    reg [1:0] digit_index;
    reg [3:0] value;
    always @* begin
        case (digit_index)
            0: value = digits[15:12];
            1: value = digits[11:8];
            2: value = digits[7:4];
            default: value = digits[3:0];
        endcase
    end
    function [7:0] encode;
        input [3:0] bcd;
        begin
            // 位序 {h,g,f,e,d,c,b,a}，共阳极低电平点亮。
            case (bcd)
                0: encode=8'hc0; 1: encode=8'hf9;
                2: encode=8'ha4; 3: encode=8'hb0;
                4: encode=8'h99; 5: encode=8'h92;
                6: encode=8'h82; 7: encode=8'hf8;
                8: encode=8'h80; 9: encode=8'h90;
                default: encode=8'hff;
            endcase
        end
    endfunction
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 0; digit_index <= 0;
            seg_n <= 8'hff; digit_en <= 0;
        end else if (restart) begin
            count <= 0; digit_index <= 0;
            seg_n <= 8'hff; digit_en <= 0;
        end else if (count == SLOT_CYCLES-1) begin
            count <= 0;
            digit_index <= digit_index + 1'b1;
            digit_en <= 0;
        end else begin
            count <= count + 1'b1;
            // 先关位选，再换段码，下一拍才打开新位。
            if (count == 0) seg_n <= encode(value);
            if (count == 1) digit_en <= 4'b0001 << digit_index;
        end
    end
endmodule
