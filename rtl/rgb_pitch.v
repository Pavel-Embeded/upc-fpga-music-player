`timescale 1ns/1ps

module rgb_pitch #(
    parameter integer CLK_HZ = 50000000,
    parameter integer ACTIVE_LOW = 1
) (
    input wire clk,
    input wire rst_n,
    input wire [1:0] track,
    input wire [4:0] note,
    input wire gate,
    output wire [2:0] rgb
);
    localparam integer DIVISOR = (CLK_HZ / 256000 > 0) ? CLK_HZ / 256000 : 1;
    localparam integer COUNT_W = (DIVISOR > 1) ? $clog2(DIVISOR) : 1;
    reg [COUNT_W-1:0] divider;
    reg [7:0] phase;
    wire [7:0] duty = (note == 0) ? 8'd0 : 8'd32 + {note, 3'b000};
    wire lit = rst_n && gate && (phase < duty);
    wire [2:0] channels = !lit ? 3'b000 :
                          (track == 0) ? 3'b001 :
                          (track == 1) ? 3'b010 : 3'b100;
    assign rgb = ACTIVE_LOW ? ~channels : channels;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin divider <= 0; phase <= 0; end
        else if (divider == DIVISOR-1) begin
            divider <= 0;
            phase <= phase + 1'b1;
        end else divider <= divider + 1'b1;
    end
endmodule
