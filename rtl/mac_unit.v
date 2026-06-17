`timescale 1ns / 1ps 

module mac_unit (
    input wire clk,
    input wire rst_n,
    input wire [7:0] p0, input wire [7:0] p1, input wire [7:0] p2,
    input wire signed [3:0] c0, input wire signed [3:0] c1, input wire signed [3:0] c2, // Changed [2:0] to [3:0]
    output reg signed [10:0] mac_out
);

    reg signed [10:0] mult0;
    reg signed [10:0] mult1;
    reg signed [10:0] mult2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mult0   <= 0;
            mult1   <= 0;
            mult2   <= 0;
            mac_out <= 0;
        end else begin
            // Stage 1: Parallel Sign-Extended Multiplication
            mult0 <= $signed({1'b0, p0}) * c0;
            mult1 <= $signed({1'b0, p1}) * c1;
            mult2 <= $signed({1'b0, p2}) * c2;

            // Stage 2: Accumulation Pipeline Stage
            mac_out <= mult0 + mult1 + mult2;
        end
    end
endmodule