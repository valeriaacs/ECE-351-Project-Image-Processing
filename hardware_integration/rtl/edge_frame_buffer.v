`timescale 1ns / 1ps

module edge_frame_buffer (
    input  wire        clk,
    input  wire        reset,

    // Processed pixels from the Sobel pipeline
    input  wire [7:0]  edge_pixel,
    input  wire        pixel_valid,

    // Display-side memory interface
    input  wire [16:0] read_addr,
    output wire        display_pixel,

    // High when all processed pixels are stored
    output reg         frame_ready
);

    localparam FIRST_INDEX = 17'd321;
    localparam LAST_INDEX  = 17'd76478;
    localparam TOTAL       = 76800;

    // One bit per pixel: 0 = black, 1 = white
    (* ram_style = "block" *)
    reg frame_memory [0:TOTAL-1];

    reg [16:0] write_addr;

    reg read_pixel;
    reg read_covered;

    // Store each valid Sobel output pixel
    always @(posedge clk) begin
        if (!reset && pixel_valid && !frame_ready)
            frame_memory[write_addr] <=
                (edge_pixel == 8'hFF);
    end

    // Manage sequential output addresses
    always @(posedge clk) begin
        if (reset) begin
            write_addr  <= FIRST_INDEX;
            frame_ready <= 1'b0;
        end else if (pixel_valid && !frame_ready) begin
            if (write_addr == LAST_INDEX)
                frame_ready <= 1'b1;
            else
                write_addr <= write_addr + 1'b1;
        end
    end

    // Synchronous display memory read
    always @(posedge clk) begin
        if (read_addr < TOTAL)
            read_pixel <= frame_memory[read_addr];

        read_covered <=
            (read_addr >= FIRST_INDEX) &&
            (read_addr <= LAST_INDEX);
    end

    // Display black before processing completes
    // and at all omitted boundary positions
    assign display_pixel =
        (frame_ready && read_covered)
        ? read_pixel : 1'b0;

endmodule
