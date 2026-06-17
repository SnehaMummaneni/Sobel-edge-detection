`timescale 1ns / 1ps
module line_buffer (
    input wire clk,
    input wire rst_n,
    input wire [7:0] pixel_in,
    input wire shift_en,
    output reg [7:0] row0,
    output reg [7:0] row1,
    output reg [7:0] row2
);

    (* ram_style = "block" *) reg [7:0] mem_line0 [0:639];
    (* ram_style = "block" *) reg [7:0] mem_line1 [0:639];

    reg [9:0] rd_ptr;
    reg [9:0] wr_ptr;

    // Separate read port - synchronous read (BRAM requirement)
    always @(posedge clk) begin
        if (shift_en) begin
            row0 <= mem_line0[rd_ptr];
            row1 <= mem_line1[rd_ptr];
            row2 <= pixel_in;
        end
    end

    // Separate write port - synchronous write (BRAM requirement)
    always @(posedge clk) begin
        if (shift_en) begin
            mem_line0[wr_ptr] <= mem_line1[rd_ptr];
            mem_line1[wr_ptr] <= pixel_in;
        end
    end

    // Pointer management
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_ptr <= 0;
            wr_ptr <= 0;
        end else if (shift_en) begin
            rd_ptr <= (rd_ptr == 639) ? 0 : rd_ptr + 1;
            wr_ptr <= (wr_ptr == 639) ? 0 : wr_ptr + 1;
        end
    end

endmodule