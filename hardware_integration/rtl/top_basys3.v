`timescale 1ns / 1ps

module top_basys3 (
    input  wire        clk,
    input  wire        reset,
    input  wire [15:0] sw,

    output reg  [3:0]  vgaRed,
    output reg  [3:0]  vgaGreen,
    output reg  [3:0]  vgaBlue,
    output reg         Hsync,
    output reg         Vsync
);

    // Synchronize external board inputs
    (* ASYNC_REG = "TRUE" *)
    reg [1:0] reset_pipe = 2'b11;

    (* ASYNC_REG = "TRUE" *)
    reg [15:0] sw_meta = 0;

    (* ASYNC_REG = "TRUE" *)
    reg [15:0] sw_sync = 0;

    always @(posedge clk) begin
        reset_pipe <= {reset_pipe[0], reset};
        sw_meta <= sw;
        sw_sync <= sw_meta;
    end

    wire rst = reset_pipe[1];

    // Single-frame processing controls
    reg started;
    reg start_pulse;
    reg [7:0] threshold;
    reg invert;

    always @(posedge clk) begin
        if (rst) begin
            started     <= 1'b0;
            start_pulse <= 1'b0;
            threshold   <= 8'd50;
            invert      <= 1'b0;
        end else begin
            start_pulse <= 1'b0;

            if (!started && sw_sync[15]) begin
                threshold   <= sw_sync[7:0];
                invert      <= sw_sync[14];
                start_pulse <= 1'b1;
                started     <= 1'b1;
            end
        end
    end

    // Integrated Sobel image processor
    wire [7:0] edge_pixel;
    wire pixel_valid;
    wire frame_done;

    top_image_processor u_processor (
        .clk(clk),
        .reset(rst),
        .start(start_pulse),
        .continuous_mode(1'b0),
        .threshold(threshold),
        .invert(invert),
        .edge_pixel_out(edge_pixel),
        .pixel_valid_out(pixel_valid),
        .frame_done(frame_done)
    );

    // VGA pixel enable: 100 MHz / 4 = 25 MHz
    reg [1:0] phase;

    always @(posedge clk) begin
        if (rst)
            phase <= 0;
        else
            phase <= phase + 1'b1;
    end

    wire pixel_tick = (phase == 2'd3);

    // VGA timing and coordinates
    wire hsync_raw;
    wire vsync_raw;
    wire video_on;
    wire [9:0] pixel_x;
    wire [9:0] pixel_y;

    vga_controller_ce u_vga (
        .clk(clk),
        .pixel_ce(pixel_tick),
        .reset(rst),
        .hsync(hsync_raw),
        .vsync(vsync_raw),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on)
    );

    // Scale 320x240 image to 640x480
    wire [16:0] image_x = {8'd0, pixel_x[9:1]};
    wire [16:0] image_y = {8'd0, pixel_y[9:1]};

    // Address = y * 320 + x
    wire [16:0] read_addr =
        video_on
        ? ((image_y << 8) +
           (image_y << 6) + image_x)
        : 17'd0;

    // Processed image storage
    wire display_pixel;
    wire frame_ready;

    edge_frame_buffer u_frame_buffer (
        .clk(clk),
        .reset(rst),
        .edge_pixel(edge_pixel),
        .pixel_valid(pixel_valid),
        .read_addr(read_addr),
        .display_pixel(display_pixel),
        .frame_ready(frame_ready)
    );

    // Register VGA signals together.
    // Memory data settles between pixel ticks.
    always @(posedge clk) begin
        if (rst) begin
            vgaRed   <= 4'h0;
            vgaGreen <= 4'h0;
            vgaBlue  <= 4'h0;
            Hsync    <= 1'b1;
            Vsync    <= 1'b1;
        end else if (pixel_tick) begin
            Hsync <= hsync_raw;
            Vsync <= vsync_raw;

            if (video_on && frame_ready &&
                display_pixel) begin
                vgaRed   <= 4'hF;
                vgaGreen <= 4'hF;
                vgaBlue  <= 4'hF;
            end else begin
                vgaRed   <= 4'h0;
                vgaGreen <= 4'h0;
                vgaBlue  <= 4'h0;
            end
        end
    end

endmodule
