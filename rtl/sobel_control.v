`timescale 1ns / 1ps

module sobel_control (
    input wire clk,
    input wire rst_n,
    input wire in_valid,
    output reg [9:0] col_count,
    output reg [8:0] row_count,
    output wire out_valid
);

    // Register stages from pixel_in to total_g in sobel_pipeline:
    // line buffer, 3x3 window, multiply, add, subtract, absolute value, sum
    localparam LATENCY = 7;

    reg [LATENCY-1:0] valid_pipe;

    // row_count/col_count are the position of the pixel being accepted now. That
    // pixel is the bottom-right corner of the 3x3 window, so the window centre is
    // (row_count - 1, col_count - 1). The centre must stay inside the 2-pixel
    // border: rows 2..477 and columns 2..637.
    wire window_valid = in_valid &&
                        (row_count >= 3) && (row_count <= 478) &&
                        (col_count >= 3) && (col_count <= 638);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            col_count  <= 0;
            row_count  <= 0;
            valid_pipe <= 0;
        end else begin
            if (in_valid) begin
                if (col_count == 639) begin
                    col_count <= 0;
                    if (row_count == 479)
                        row_count <= 0;
                    else
                        row_count <= row_count + 1;
                end else begin
                    col_count <= col_count + 1;
                end
            end

            // Delay the masked valid by the same number of cycles as the datapath
            valid_pipe <= {valid_pipe[LATENCY-2:0], window_valid};
        end
    end

    assign out_valid = valid_pipe[LATENCY-1];

endmodule