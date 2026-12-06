
`timescale 1ns / 1ps

// ECE 351 - Week 9 Task 1
// Original module author: Valeria Yanez G.
// Proposed BRAM sequencing and coordinate correction.
// Local experimental implementation.

module bram_reader_fsm #(
    parameter IMG_WIDTH  = 320,
    parameter IMG_HEIGHT = 240,
    parameter MAX_ADDR   = (IMG_WIDTH * IMG_HEIGHT) - 1
)(
    input  wire        clk,
    input  wire        reset,
    input  wire        start,
    input  wire        continuous_mode,
    input  wire [7:0]  pixel_in,

    output reg  [16:0] addr,
    output reg         bram_en,
    output wire [7:0]  pixel_out,
    output reg  [8:0]  x_coord,
    output reg  [7:0]  y_coord,
    output wire        is_border,
    output reg         valid_out,
    output reg         done
);

    localparam [1:0] IDLE  = 2'b00,
                     READ  = 2'b01,
                     FLUSH = 2'b10,
                     DONE  = 2'b11;

    reg [1:0] state;

    // BRAM output is already registered.
    assign pixel_out = pixel_in;

    // Identify border pixels using output coordinates.
    assign is_border =
        (x_coord == 0) ||
        (x_coord == IMG_WIDTH - 1) ||
        (y_coord == 0) ||
        (y_coord == IMG_HEIGHT - 1);

    always @(posedge clk) begin

        if (reset) begin

            state     <= IDLE;
            addr      <= 17'd0;
            bram_en   <= 1'b0;
            valid_out <= 1'b0;
            done      <= 1'b0;
            x_coord   <= 9'd0;
            y_coord   <= 8'd0;

        end else begin

            case (state)

                IDLE: begin

                    done      <= 1'b0;
                    valid_out <= 1'b0;
                    addr      <= 17'd0;
                    x_coord   <= 9'd0;
                    y_coord   <= 8'd0;

                    if (start) begin
                        bram_en <= 1'b1;
                        state   <= READ;
                    end else begin
                        bram_en <= 1'b0;
                    end

                end

                READ: begin

                    done <= 1'b0;

                    // Assert valid when synchronous
                    // BRAM produces the requested pixel.
                    valid_out <= 1'b1;

                    // Coordinates correspond to the
                    // address sampled by BRAM.
                    if (addr == 0) begin

                        x_coord <= 9'd0;
                        y_coord <= 8'd0;

                    end else if (
                        x_coord == IMG_WIDTH - 1
                    ) begin

                        x_coord <= 9'd0;
                        y_coord <= y_coord + 8'd1;

                    end else begin

                        x_coord <= x_coord + 9'd1;

                    end

                    // Request the next pixel.
                    if (addr < MAX_ADDR) begin

                        addr    <= addr + 17'd1;
                        bram_en <= 1'b1;

                    end else begin

                        bram_en <= 1'b0;
                        state   <= FLUSH;

                    end

                end

                FLUSH: begin

                    // Final valid pixel is consumed
                    // by the downstream module.
                    // Do not generate a duplicate pixel.
                    valid_out <= 1'b0;
                    bram_en   <= 1'b0;
                    done      <= 1'b1;

                    if (continuous_mode && start) begin

                        addr    <= 17'd0;
                        bram_en <= 1'b1;
                        state   <= READ;

                    end else begin

                        state <= DONE;

                    end

                end

                DONE: begin

                    bram_en   <= 1'b0;
                    valid_out <= 1'b0;
                    done      <= 1'b1;

                    if (!start)
                        state <= IDLE;

                end

                default: begin

                    state     <= IDLE;
                    bram_en   <= 1'b0;
                    valid_out <= 1'b0;
                    done      <= 1'b0;

                end

            endcase

        end

    end

endmodule
