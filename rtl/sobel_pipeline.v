`timescale 1ns / 1ps 

module sobel_pipeline (
    input wire clk,
    input wire rst_n,
    input wire [7:0] pixel_in,
    input wire in_valid,
    output wire [7:0] edge_out,
    output wire out_valid
);

    // Matrix line structural wires
    wire [7:0] r0, r1, r2;
    
    // Sliding 3x3 Spatial Register Arrays Matrix
    reg [7:0] t0, t1, t2;
    reg [7:0] m0, m1, m2;
    reg [7:0] b0, b1, b2;

    // Direct MAC Interface Wires
    wire signed [10:0] gx_right, gx_left;
    wire signed [10:0] gy_bottom, gy_top;
    
    reg signed [11:0] gx_total, gy_total;
    reg [11:0] abs_gx, abs_gy;
    reg [11:0] total_g;

    wire [9:0] current_col;
    wire [8:0] current_row;
    wire calc_valid;
    
    localparam THRESHOLD = 8'd70; // Clean baseline threshold

    // 1. Line Buffer Engine Instance
    line_buffer u_buffer (
        .clk(clk), .rst_n(rst_n),
        .pixel_in(pixel_in), .shift_en(in_valid),
        .row0(r0), .row1(r1), .row2(r2)
    );

    // 2. Localized 3x3 Window Matrix Shift Pipeline Logic
    // The line buffer outputs update one cycle after in_valid, so the window
    // shifts on a one-cycle delayed enable. This keeps the window correct when
    // in_valid has gaps.
    reg window_en;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            window_en <= 1'b0;
        else
            window_en <= in_valid;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            t0 <= 0; t1 <= 0; t2 <= 0;
            m0 <= 0; m1 <= 0; m2 <= 0;
            b0 <= 0; b1 <= 0; b2 <= 0;
        end else if (window_en) begin
            t0 <= r0; t1 <= t0; t2 <= t1;
            m0 <= r1; m1 <= m0; m2 <= m1;
            b0 <= r2; b1 <= b0; b2 <= b1;
        end
    end

    // 3. Parallel Compute Core Engine Instantiations (Corrected Matrix Grouping)
    
    // --- Gx Math Path ---
    mac_unit u_mac_gx_right (
        .clk(clk), .rst_n(rst_n),
        .p0(t0), .p1(m0), .p2(b0),              // Right Column
        .c0(4'sd1), .c1(4'sd2), .c2(4'sd1),
        .mac_out(gx_right)
    );

    mac_unit u_mac_gx_left (
        .clk(clk), .rst_n(rst_n),
        .p0(t2), .p1(m2), .p2(b2),              // Left Column
        .c0(4'sd1), .c1(4'sd2), .c2(4'sd1),
        .mac_out(gx_left)
    );

    // --- Gy Math Path ---
    mac_unit u_mac_gy_bottom (
        .clk(clk), .rst_n(rst_n),
        .p0(b0), .p1(b1), .p2(b2),              // Bottom Row
        .c0(4'sd1), .c1(4'sd2), .c2(4'sd1),
        .mac_out(gy_bottom)
    );

    mac_unit u_mac_gy_top (
        .clk(clk), .rst_n(rst_n),
        .p0(t0), .p1(t1), .p2(t2),              // Top Row
        .c0(4'sd1), .c1(4'sd2), .c2(4'sd1),
        .mac_out(gy_top)
    );

    // 4. Controller Subsystem Management Engine
    sobel_control u_ctrl (
        .clk(clk), .rst_n(rst_n),
        .in_valid(in_valid),
        .col_count(current_col), .row_count(current_row),
        .out_valid(calc_valid)
    );

    // 5. Final Pipelined Stage: Subtract, Absolute Sum, and Sync
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            gx_total <= 0; gy_total <= 0;
            abs_gx   <= 0; abs_gy   <= 0;
            total_g  <= 0;
        end else begin
            // Cycle 1 after MAC outputs drop: Subtract opposites sides
            gx_total <= $signed(gx_right) - $signed(gx_left);
            gy_total <= $signed(gy_bottom) - $signed(gy_top);

            // Cycle 2: Compute absolute magnitudes safely
            abs_gx <= (gx_total < 0) ? -gx_total : gx_total;
            abs_gy <= (gy_total < 0) ? -gy_total : gy_total;

            // Cycle 3: Accumulate full gradient strength
            total_g <= abs_gx + abs_gy;
        end
    end

    // Direct Binary Out Mapping Configuration
    assign edge_out  = (calc_valid && (total_g > THRESHOLD)) ? 8'hFF : 8'h00;
    assign out_valid = calc_valid;

endmodule