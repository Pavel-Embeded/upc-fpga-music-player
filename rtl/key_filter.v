`timescale 1ns/1ps

module key_filter #(
    parameter integer CLK_HZ = 50000000,
    parameter integer DEBOUNCE_MS = 10
) (
    input wire clk,
    input wire rst_n,
    input wire key_n,
    output reg press
);
    localparam integer FILTER_CYCLES = (CLK_HZ / 1000 * DEBOUNCE_MS > 0) ?
                                      CLK_HZ / 1000 * DEBOUNCE_MS : 1;
    localparam integer COUNT_W = (FILTER_CYCLES > 1) ? $clog2(FILTER_CYCLES) : 1;
    (* ASYNC_REG = "TRUE" *) reg [1:0] sync_ff;
    reg stable_n;
    reg [COUNT_W-1:0] count;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) sync_ff <= 2'b11;
        else sync_ff <= {sync_ff[0], key_n};
    end
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            stable_n <= 1'b1;
            count <= 0;
            press <= 1'b0;
        end else begin
            press <= 1'b0;
            if (sync_ff[1] == stable_n) count <= 0;
            else if (count == FILTER_CYCLES - 1) begin
                stable_n <= sync_ff[1];
                count <= 0;
                press <= !sync_ff[1];
            end else count <= count + 1'b1;
        end
    end
endmodule
