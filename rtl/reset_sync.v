`timescale 1ns/1ps

module reset_sync (
    input wire clk,
    input wire async_rst_n,
    output wire rst_n
);
    (* ASYNC_REG = "TRUE" *) reg [1:0] sync_ff;
    // 复位立即生效，释放经过两级同步。
    always @(posedge clk or negedge async_rst_n) begin
        if (!async_rst_n) sync_ff <= 2'b00;
        else sync_ff <= {sync_ff[0], 1'b1};
    end
    assign rst_n = sync_ff[1];
endmodule
