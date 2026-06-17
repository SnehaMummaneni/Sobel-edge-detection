`timescale 1ns / 1ps

module sobel_control (
    input wire clk,
    input wire rst_n,
    input wire in_valid,
    output reg [9:0] col_count,
    output reg [8:0] row_count,
    output reg out_valid
);

    // Delays tracking matching internal pipeline arithmetic execution cycles
    reg [3:0] valid_pipe; 

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            col_count  <= 0;
            row_count  <= 0;
            valid_pipe <= 0;
            out_valid  <= 0;
        end else begin
            // Control coordinates increment tracking logic loop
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

            // Shift status signals along execution latency window delay chain
            valid_pipe <= {valid_pipe[2:0], in_valid};
            
            // Mask out boundary edges frame borders where Sobel kernel math is invalid
            if ((row_count <= 1) || (row_count >= 478) || (col_count <= 1) || (col_count >= 638))
                out_valid <= 1'b0;
            else
                out_valid <= valid_pipe[3];
        end
    end
endmodule