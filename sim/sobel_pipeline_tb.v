`timescale 1ns / 1ps

module sobel_pipeline_tb;

    parameter WIDTH  = 640;
    parameter HEIGHT = 480;
    parameter TOTAL_PIXELS = WIDTH * HEIGHT;

    reg clk;
    reg rst_n;
    reg [7:0] pixel_in;
    reg in_valid;
    
    wire [7:0] edge_out;
    wire out_valid;

    // Buffer Memory Array Setup 
    reg [7:0] test_memory [0:TOTAL_PIXELS-1];
    integer i, out_file_id;
    integer write_count = 0;
    reg loop_en = 1;

    // Instantiate Design Unit Under Test (MATCHED EXACTLY TO YOUR TOP MODULE PORTS)
    sobel_pipeline uut (
        .clk(clk),
        .rst_n(rst_n),
        .pixel_in(pixel_in),
        .in_valid(in_valid),
        .edge_out(edge_out),
        .out_valid(out_valid)
    );

    // Generate System Simulation Clock (50 MHz -> 20ns period)
    always #10 clk = ~clk;


    // Concurrent Block Monitoring Edge Out Streams (RAW BINARY VERSION)
    initial begin
        // "wb" opens the file in Raw Binary Write mode
        out_file_id = $fopen("output.raw", "wb");
        if (out_file_id == 0) begin
            $display("[ERROR]: Could not create output.raw!");
            $finish;
        end
        
        while (loop_en) begin
            @(posedge clk);
            if (out_valid) begin
                // %c writes the data as a raw 8-bit byte directly to disk
                $fwrite(out_file_id, "%c", edge_out);
                write_count = write_count + 1;
                
                if (write_count % 50000 == 0) begin
                    $display("[PROGRESS]: Captured and written %0d binary bytes...", write_count);
                end
            end
        end
    end

    // Primary Input Driver Stimulus Control Flow Loop Execution
    initial begin
        // Initialize Inputs
        clk = 0;
        rst_n = 0; // Assert Reset State (Active Low)
        in_valid = 0;
        pixel_in = 0;
        loop_en = 1;
        
        #100;
        @(posedge clk);
        rst_n = 1; // Release Reset State
        #40;

        // Load the image hex sequence 
        $readmemh("image.hex", test_memory);
        $display("[SIMULATION STARTING]: Pumping data streams into target arrays...");

        // Stream raw pixels vector matrix clock-by-clock
        for (i = 0; i < TOTAL_PIXELS; i = i + 1) begin
            @(posedge clk);
            // Nonblocking, so the design samples the old value at this edge (no race)
            pixel_in <= test_memory[i];
            in_valid <= 1;
        end

        // Clean-up and pipeline flush sequence
        @(posedge clk);
        in_valid <= 0;
        pixel_in <= 0;
        
        $display("[DRIVE COMPLETE]: All input pixels sent. Flushing remaining line buffers...");
        
        // Let the remaining row delay elements flush out completely
        repeat(2500) @(posedge clk); 
        
        // Orderly File Close Sequence
        loop_en = 0; // Stop the monitoring block safely
        @(posedge clk);
        $fclose(out_file_id);
        $display("[SIMULATION SUCCESSFUL]: Text processing dumped. Captured %0d calculated edge values.", write_count);
        $finish;
    end

endmodule