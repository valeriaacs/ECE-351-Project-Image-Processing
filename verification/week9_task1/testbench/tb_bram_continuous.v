
`timescale 1ns / 1ps

// ECE 351 - Week 9 Task 1
// Independent continuous-mode BRAM reader test.
// Tests three consecutive image frames.

module tb_bram_continuous;

    localparam IMG_WIDTH = 320;
    localparam IMG_HEIGHT = 240;
    localparam FRAME_PIXELS = IMG_WIDTH * IMG_HEIGHT;
    localparam NUM_FRAMES = 3;
    localparam TOTAL_PIXELS = FRAME_PIXELS * NUM_FRAMES;

    reg clk = 0;
    reg reset = 1;
    reg start = 0;
    reg continuous_mode = 1;

    reg [7:0] pixel_in = 0;

    wire [16:0] addr;
    wire bram_en;
    wire [7:0] pixel_out;
    wire [8:0] x_coord;
    wire [7:0] y_coord;
    wire is_border;
    wire valid_out;
    wire done;

    integer read_count = 0;
    integer pixel_count = 0;
    integer frame_count = 0;

    integer address_errors = 0;
    integer pixel_errors = 0;
    integer x_errors = 0;
    integer y_errors = 0;
    integer border_errors = 0;
    integer valid_errors = 0;
    integer frame_errors = 0;

    integer expected_index;
    integer expected_x;
    integer expected_y;

    reg expected_border;
    reg previous_done = 0;
    reg previous_request = 0;

    // 100 MHz clock.
    always #5 clk = ~clk;

    bram_reader_fsm dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .continuous_mode(continuous_mode),
        .pixel_in(pixel_in),
        .addr(addr),
        .bram_en(bram_en),
        .pixel_out(pixel_out),
        .x_coord(x_coord),
        .y_coord(y_coord),
        .is_border(is_border),
        .valid_out(valid_out),
        .done(done)
    );

    // Deterministic pixel pattern.
    function [7:0] test_pixel;
        input integer address;
        begin
            test_pixel = (address * 37)
                         ^ (address >> 8);
        end
    endfunction

    // Single-cycle synchronous BRAM model.
    always @(posedge clk) begin

        if (!reset && bram_en)
            pixel_in <= test_pixel(addr);

    end

    // Independent verification monitor.
    always @(posedge clk) begin

        if (reset) begin

            previous_done = 0;
            previous_request = 0;

        end else begin

            // Valid output must correspond to
            // the previous clock's memory request.
            if (valid_out !== previous_request)
                valid_errors = valid_errors + 1;

            // Verify BRAM address sequencing.
            if (bram_en) begin

                if (addr !== (read_count % FRAME_PIXELS))
                    address_errors = address_errors + 1;

                read_count = read_count + 1;

            end

            // Verify each valid output pixel.
            if (valid_out) begin

                expected_index =
                    pixel_count % FRAME_PIXELS;

                expected_x =
                    expected_index % IMG_WIDTH;

                expected_y =
                    expected_index / IMG_WIDTH;

                expected_border =
                    (expected_x == 0) ||
                    (expected_x == IMG_WIDTH - 1) ||
                    (expected_y == 0) ||
                    (expected_y == IMG_HEIGHT - 1);

                if (pixel_out !== test_pixel(expected_index))
                    pixel_errors = pixel_errors + 1;

                if (x_coord !== expected_x)
                    x_errors = x_errors + 1;

                if (y_coord !== expected_y)
                    y_errors = y_errors + 1;

                if (is_border !== expected_border)
                    border_errors = border_errors + 1;

                pixel_count = pixel_count + 1;

            end

            // Count rising edges of frame completion.
            if (done && !previous_done) begin

                frame_count = frame_count + 1;

                if (pixel_count != frame_count * FRAME_PIXELS)
                    frame_errors = frame_errors + 1;

                $display(
                    "Frame %0d completed | Total pixels: %0d",
                    frame_count,
                    pixel_count
                );

            end

            previous_done = done;
            previous_request = bram_en;

        end

    end

    // Main test procedure.
    initial begin

        $display("======================================");
        $display("ECE 351 - Continuous BRAM Verification");
        $display("======================================");

        repeat (5) @(negedge clk);
        reset = 0;

        // Hold start high for continuous operation.
        @(negedge clk);
        start = 1;

        // Allow two frames and half of the third.
        wait (
            pixel_count >=
            (2 * FRAME_PIXELS + FRAME_PIXELS / 2)
        );

        // Prevent a fourth frame from starting.
        @(negedge clk);
        start = 0;

        // Wait for the third frame to finish.
        wait (frame_count >= NUM_FRAMES);

        // Confirm no additional pixels are generated.
        repeat (20) @(negedge clk);

        $display("");
        $display("======================================");
        $display("CONTINUOUS MODE VERIFICATION SUMMARY");
        $display("======================================");

        $display("Expected frames: %0d", NUM_FRAMES);
        $display("Completed frames: %0d", frame_count);

        $display("Expected pixels: %0d", TOTAL_PIXELS);
        $display("Received pixels: %0d", pixel_count);
        $display("BRAM read requests: %0d", read_count);

        $display("Address errors: %0d", address_errors);
        $display("Pixel errors: %0d", pixel_errors);
        $display("X coordinate errors: %0d", x_errors);
        $display("Y coordinate errors: %0d", y_errors);
        $display("Border errors: %0d", border_errors);
        $display("Valid timing errors: %0d", valid_errors);
        $display("Frame completion errors: %0d", frame_errors);

        if (
            frame_count == NUM_FRAMES &&
            pixel_count == TOTAL_PIXELS &&
            read_count == TOTAL_PIXELS &&
            address_errors == 0 &&
            pixel_errors == 0 &&
            x_errors == 0 &&
            y_errors == 0 &&
            border_errors == 0 &&
            valid_errors == 0 &&
            frame_errors == 0 &&
            bram_en === 1'b0 &&
            valid_out === 1'b0
        ) begin

            $display("RESULT: PASS");

        end else begin

            $fatal(1, "RESULT: FAIL");

        end

        $display("======================================");
        $finish;

    end

    // Simulation timeout.
    initial begin

        #4000000;
        $fatal(1, "FAIL: Simulation timeout");

    end

endmodule
