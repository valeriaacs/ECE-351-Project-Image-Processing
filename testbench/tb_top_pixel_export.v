`timescale 1ns / 1ps

// ECE 351 - Week 8 Task 2
// Integrated top-level pixel export testbench.
//
// Exports valid processed pixels to output_image.txt.
// Uses the official top_image_processor module
// and the four-stage Sobel ALU.
//
// Output remains diagnostic until the previously
// identified pipeline alignment defects are resolved.

module tb_top_pixel_export;

    localparam IMG_WIDTH = 320;
    localparam IMG_HEIGHT = 240;
    localparam NUM_PIXELS = IMG_WIDTH * IMG_HEIGHT;

    // Expected output count for current architecture.
    localparam EXPECTED_OUTPUTS =
        NUM_PIXELS - 2*IMG_WIDTH - 2;

    // Clock and control signals.
    reg clk;
    reg reset;
    reg start;
    reg continuous_mode;
    reg [7:0] threshold;
    reg invert;

    // Top-level output signals.
    wire [7:0] edge_pixel_out;
    wire pixel_valid_out;
    wire frame_done;

    // File export and verification counters.
    integer output_file;
    integer exported_count;
    integer black_count;
    integer white_count;
    integer invalid_count;
    integer window_count;
    integer timing_errors;

    // Reference valid-signal pipeline.
    reg [3:0] expected_valid;

    // Instantiate the official integrated top.
    top_image_processor #(
        .IMG_WIDTH(IMG_WIDTH),
        .IMG_HEIGHT(IMG_HEIGHT)
    ) dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .continuous_mode(continuous_mode),
        .threshold(threshold),
        .invert(invert),
        .edge_pixel_out(edge_pixel_out),
        .pixel_valid_out(pixel_valid_out),
        .frame_done(frame_done)
    );

    // Generate a 100 MHz clock.
    initial clk = 0;
    always #5 clk = ~clk;

    // Monitor and export processed pixels.
    always @(posedge clk) begin

        if (reset) begin

            expected_valid = 4'b0000;

        end else begin

            // Track windows entering the four-stage ALU.
            if (dut.window_valid)
                window_count = window_count + 1;

            expected_valid = {
                expected_valid[2:0],
                dut.window_valid
            };

            // Allow registered outputs to update.
            #1;

            // Check four-stage valid synchronization.
            if (pixel_valid_out !== expected_valid[3])
                timing_errors = timing_errors + 1;

            // Export only valid processed pixels.
            if (pixel_valid_out === 1'b1) begin

                // Write one decimal pixel per line.
                $fwrite(output_file, "%0d\n",
                        edge_pixel_out);

                exported_count = exported_count + 1;

                // Verify binary edge pixel values.
                if (edge_pixel_out === 8'h00)
                    black_count = black_count + 1;

                else if (edge_pixel_out === 8'hFF)
                    white_count = white_count + 1;

                else
                    invalid_count = invalid_count + 1;

            end
        end
    end

    // Simulation stimulus.
    initial begin

        reset = 1;
        start = 0;
        continuous_mode = 0;

        threshold = 8'd50;
        invert = 0;

        exported_count = 0;
        black_count = 0;
        white_count = 0;
        invalid_count = 0;
        window_count = 0;
        timing_errors = 0;

        expected_valid = 4'b0000;

        // Open output file for writing.
        output_file = $fopen("output_image.txt", "w");

        if (output_file == 0)
            $fatal(1, "Cannot create output_image.txt");

        $display("======================================");
        $display("ECE 351 - Week 8 Task 2");
        $display("Top-Level Processed Pixel Export");
        $display("======================================");
        $display("Image dimensions: %0d x %0d",
                 IMG_WIDTH, IMG_HEIGHT);
        $display("Threshold: %0d", threshold);

        // Release reset.
        repeat (5) @(negedge clk);
        reset = 0;

        // Trigger single-frame processing.
        repeat (2) @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        // Wait for BRAM frame readout completion.
        wait (frame_done === 1'b1);

        // Drain remaining pipeline stages.
        repeat (20) @(negedge clk);

        // Close the exported image file.
        $fclose(output_file);

        // Print verification summary.
        $display("");
        $display("======================================");
        $display("PIXEL EXPORT VERIFICATION SUMMARY");
        $display("======================================");

        $display("Image pixels:       %0d", NUM_PIXELS);
        $display("Expected outputs:   %0d",
                 EXPECTED_OUTPUTS);
        $display("Valid windows:      %0d", window_count);
        $display("Exported pixels:    %0d", exported_count);
        $display("Black pixels:       %0d", black_count);
        $display("White pixels:       %0d", white_count);
        $display("Invalid pixels:     %0d", invalid_count);
        $display("Valid timing errors:%0d", timing_errors);
        $display("Missing positions:  %0d",
                 NUM_PIXELS-exported_count);

        $display("Output file: output_image.txt");

        if ((exported_count == EXPECTED_OUTPUTS) &&
            (exported_count == window_count) &&
            (invalid_count == 0) &&
            (timing_errors == 0) &&
            (black_count + white_count == exported_count))

            $display("EXPORT RESULT: PASS");

        else
            $display("EXPORT RESULT: FAIL");

        $display("NOTE: Export verification only.");
        $display("End-to-end image correctness not certified.");
        $display("======================================");

        $finish;
    end

    // Simulation timeout protection.
    initial begin
        #2000000;
        $fatal(1, "Simulation timeout");
    end

endmodule
