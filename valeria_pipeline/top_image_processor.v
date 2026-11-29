`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Portland State University
// ECE 351
// Author Name: Valeria Yanez G.
// Module Name: top_image_processor
// Project Name: Pipelined Sobel + Manhattan Gradient Edge Detector
// Target Devices: Digilent Basys 3 
// Description: Top-level pipeline integrating BRAM storage, FSMD controller,
//              dual-port BRAM line buffer, 3x3 sliding window, and Jose's
//              4-stage Sobel/Manhattan edge_threshold_alu with border clamping.
//////////////////////////////////////////////////////////////////////////////////

module top_image_processor #(
    parameter IMG_WIDTH  = 320,
    parameter IMG_HEIGHT = 240
)(
    input  wire        clk,             // 100 MHz Basys 3 clock (W5)
    input  wire        reset,           // Active-high reset (BTNC / U18)
    input  wire        start,           // Start frame processing (SW[15])
    input  wire        continuous_mode, // 0: single-frame (sim), 1: continuous VGA loop
    input  wire [7:0]  threshold,       // Edge threshold value (SW[7:0])
    input  wire        invert,          // Black/white edge inversion toggle (SW[14])

    output wire [7:0]  edge_pixel_out,  // Final 8-bit binary edge pixel (8'hFF or 8'h00)
    output wire        pixel_valid_out, // High when edge_pixel_out is valid
    output wire        frame_done       // High when full frame readout completes (LED[0])
);

    // 3x3 sliding window wires from pipeline_datapath
    wire [7:0] p00, p01, p02;
    wire [7:0] p10, p11, p12;
    wire [7:0] p20, p21, p22;
    wire       window_valid;
    wire       is_border_win;

    // Pack 3x3 window into 72-bit bus matching Alex's P11..P33 layout
    wire [71:0] window_bus_72;
    assign window_bus_72 = {
        p00, p01, p02,
        p10, p11, p12,
        p20, p21, p22
    };

    // Outputs from Alex's 4-stage edge_threshold_alu
    wire [7:0] alu_edge_pixel;
    wire       alu_output_valid;

    // 1. Memory + FSMD + Line Buffer + 3x3 Window Datapath
    pipeline_datapath #(
        .IMG_WIDTH  (IMG_WIDTH),
        .IMG_HEIGHT (IMG_HEIGHT)
    ) u_datapath (
        .clk             (clk),
        .reset           (reset),
        .start           (start),
        .continuous_mode (continuous_mode),
        .p00(p00), .p01(p01), .p02(p02),
        .p10(p10), .p11(p11), .p12(p12),
        .p20(p20), .p21(p21), .p22(p22),
        .window_valid    (window_valid),
        .is_border_out   (is_border_win),
        .frame_done      (frame_done)
    );

    // 2. Alex's 4-Stage Pipelined Sobel + Manhattan Gradient ALU
    edge_threshold_alu u_edge_alu (
        .pixel_clk    (clk),
        .reset        (reset),
        .input_valid  (window_valid),
        .pixels_in    (window_bus_72),
        .threshold    (threshold),
        .invert       (invert),
        .edge_pixel   (alu_edge_pixel),
        .output_valid (alu_output_valid)
    );

    // 3. 4-Stage Shift Register to Align is_border_win with ALU Latency
    reg [3:0] border_alu_sr;
    always @(posedge clk) begin
        if (reset) begin
            border_alu_sr <= 4'b1111;
        end else begin
            border_alu_sr <= {border_alu_sr[2:0], is_border_win};
        end
    end

    // Clamp 1-pixel outer border to black (8'h00) while preserving valid strobe
    assign pixel_valid_out = alu_output_valid;
    assign edge_pixel_out  = border_alu_sr[3] ? 8'h00 : alu_edge_pixel;

endmodule