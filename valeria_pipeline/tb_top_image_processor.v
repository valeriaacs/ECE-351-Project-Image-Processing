`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Portland State University
// Engineer: Valeria Yanez
// 
// Create Date: 12/02/2026 02:23:57 PM
// Design Name: testbench
// Module Name: tb_top_image_processor
// Project Name: ECE 351 - Edge Detector  
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module tb_top_image_processor;

    reg        clk;
    reg        reset;
    reg        start;
    reg        continuous_mode;
    reg  [7:0] threshold;
    reg        invert;

    wire [7:0] edge_pixel_out;
    wire       pixel_valid_out;
    wire       frame_done;

    integer valid_pixel_count;
    integer edge_hit_count;

    top_image_processor #(
        .IMG_WIDTH  (320),
        .IMG_HEIGHT (240)
    ) dut (
        .clk             (clk),
        .reset           (reset),
        .start           (start),
        .continuous_mode (continuous_mode),
        .threshold       (threshold),
        .invert          (invert),
        .edge_pixel_out  (edge_pixel_out),
        .pixel_valid_out (pixel_valid_out),
        .frame_done      (frame_done)
    );

    // 100 MHz clock (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Count valid output pixels and detected edge pixels
    always @(posedge clk) begin
        if (reset) begin
            valid_pixel_count <= 0;
            edge_hit_count    <= 0;
        end else if (pixel_valid_out) begin
            valid_pixel_count <= valid_pixel_count + 1;
            if (edge_pixel_out == 8'hFF)
                edge_hit_count <= edge_hit_count + 1;
        end
    end

    initial begin
        reset           = 1'b1;
        start           = 1'b0;
        continuous_mode = 1'b0;
        threshold       = 8'd25; // Moderate gradient threshold (scaled x8 = 200)
        invert          = 1'b0;

        #50;
        reset = 1'b0;
        #20;
        start = 1'b1;

        // Wait for full 320x240 frame (~768 us at 100 MHz)
        wait (frame_done == 1'b1);
        #200; // Allow final pipeline stages to flush

        $display("=== Full-Frame Verification Complete ===");
        $display("Valid window pixels emitted : %0d", valid_pixel_count);
        $display("Edge pixels detected (0xFF) : %0d", edge_hit_count);
        $stop;
    end

endmodule
