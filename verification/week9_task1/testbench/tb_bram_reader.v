`timescale 1ns / 1ps

// ECE 351 - Week 9 Task 1
// Independent BRAM reader regression test.
// Assumes single-cycle synchronous BRAM.

module tb_bram_reader;

    localparam IMG_WIDTH = 320;
    localparam IMG_HEIGHT = 240;
    localparam TOTAL_PIXELS = IMG_WIDTH * IMG_HEIGHT;

    reg clk = 0;
    reg reset = 1;
    reg start = 0;
    reg continuous_mode = 0;

    reg [7:0] pixel_in = 0;

    wire [16:0] addr;
    wire bram_en;
    wire [7:0] pixel_out;
    wire [8:0] x_coord;
    wire [7:0] y_coord;
    wire is_border;
    wire valid_out;
    wire done;

    integer pixel_count = 0;
    integer read_count = 0;

    integer pixel_errors = 0;
    integer x_errors = 0;
    integer y_errors = 0;
    integer border_errors = 0;
    integer address_errors = 0;

    integer expected_x;
    integer expected_y;
    reg expected_border;

    // 100 MHz clock.
    always #5 clk = ~clk;

    // BRAM reader under test.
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

    // Deterministic test pixel pattern.
    // Each address produces a predictable pixel.
    function [7:0] test_pixel;
        input integer address;
        begin
            test_pixel = (address * 37)
                         ^ (address >> 8);
        end
    endfunction

    // Model a synchronous, single-cycle BRAM.
    always @(posedge clk) begin
        if (!reset && bram_en) begin
            pixel_in <= test_pixel(addr);
        end
    end

    // Monitor signals at the same clock edge
    // used by downstream synchronous modules.
    always @(posedge clk) begin

        if (!reset) begin

            // Verify memory read requests.
            if (bram_en) begin

                if (addr !== read_count)
                    address_errors =
                        address_errors + 1;

                read_count = read_count + 1;

            end

            // Verify each delivered pixel.
            if (valid_out) begin

                expected_x = pixel_count % IMG_WIDTH;
                expected_y = pixel_count / IMG_WIDTH;

                expected_border =
                    (expected_x == 0) ||
                    (expected_x == IMG_WIDTH - 1) ||
                    (expected_y == 0) ||
                    (expected_y == IMG_HEIGHT - 1);

                // Verify pixel sequencing.
                if (pixel_out !== test_pixel(pixel_count)) begin

                    if (pixel_errors < 5)
                        $display(
                            "PIXEL FAIL: index=%0d actual=%0d expected=%0d",
                            pixel_count,
                            pixel_out,
                            test_pixel(pixel_count)
                        );

                    pixel_errors = pixel_errors + 1;

                end

                // Verify horizontal coordinates.
                if (x_coord !== expected_x) begin

                    if (x_errors < 5)
                        $display(
                            "X FAIL: index=%0d actual=%0d expected=%0d",
                            pixel_count,
                            x_coord,
                            expected_x
                        );

                    x_errors = x_errors + 1;

                end

                // Verify vertical coordinates.
                if (y_coord !== expected_y)
                    y_errors = y_errors + 1;

                // Verify border identification.
                if (is_border !== expected_border)
                    border_errors = border_errors + 1;

                pixel_count = pixel_count + 1;

            end

        end

    end

    // Main test procedure.
    initial begin

        $display("======================================");
        $display("ECE 351 - BRAM Reader Regression");
        $display("======================================");

        // Apply reset.
        repeat (5) @(negedge clk);
        reset = 0;

        // Start one complete frame.
        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        // Wait for frame completion.
        wait (done === 1'b1);

        // Allow any remaining outputs to arrive.
        repeat (10) @(negedge clk);

        $display("");
        $display("======================================");
        $display("BRAM READER VERIFICATION SUMMARY");
        $display("======================================");

        $display("Expected pixels: %0d", TOTAL_PIXELS);
        $display("Received pixels: %0d", pixel_count);
        $display("BRAM read requests: %0d", read_count);

        $display("Address errors: %0d", address_errors);
        $display("Pixel errors: %0d", pixel_errors);
        $display("X coordinate errors: %0d", x_errors);
        $display("Y coordinate errors: %0d", y_errors);
        $display("Border errors: %0d", border_errors);

        if (
            pixel_count == TOTAL_PIXELS &&
            read_count == TOTAL_PIXELS &&
            address_errors == 0 &&
            pixel_errors == 0 &&
            x_errors == 0 &&
            y_errors == 0 &&
            border_errors == 0
        )
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");

        $display("======================================");

        $finish;

    end

    // Prevent an infinite simulation if done
    // is never asserted.
    initial begin
        #2000000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
