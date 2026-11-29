`timescale 1ns / 1ps

// ECE 351 - Week 8
// Independent C-to-RTL Sobel verification.
//
// Tests arithmetic correctness, threshold scaling,
// inversion, valid timing and pipeline draining.

module tb_sobel_reference;

    localparam NUM_TESTS = 1024;

    // Clock and control signals.
    reg pixel_clk;
    reg reset;
    reg input_valid;

    reg [71:0] pixels_in;
    reg [7:0] threshold;
    reg invert;

    wire [7:0] edge_pixel;
    wire output_valid;

    // Test vector file.
    integer vector_file;
    integer scan_result;
    integer test_index;

    reg [71:0] vector_pixels;
    reg [7:0] vector_threshold;
    reg vector_invert;
    reg [11:0] vector_magnitude;
    reg [7:0] vector_edge;

    reg [1023:0] extra_token;

    // Independent four-stage reference pipeline.
    reg [3:0] expected_valid;

    reg [11:0] expected_magnitude [0:3];
    reg [7:0] expected_edge [0:3];

    integer expected_index [0:3];

    // Verification counters.
    integer inputs_sent;
    integer magnitude_checks;
    integer output_checks;

    integer magnitude_errors;
    integer pixel_errors;
    integer valid_errors;
    integer invalid_pixel_errors;

    integer total_errors;
    integer i;

    // Jose's four-stage Sobel ALU.
    edge_threshold_alu dut (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .input_valid(input_valid),
        .pixels_in(pixels_in),
        .threshold(threshold),
        .invert(invert),
        .edge_pixel(edge_pixel),
        .output_valid(output_valid)
    );

    // 100 MHz simulation clock.
    initial pixel_clk = 0;
    always #5 pixel_clk = ~pixel_clk;

    // Advance the hardware and reference pipeline
    // by one clock cycle.
    task step_pipeline;

        input drive_valid;
        input [71:0] drive_pixels;
        input [7:0] drive_threshold;
        input drive_invert;
        input [11:0] drive_magnitude;
        input [7:0] drive_edge;
        input integer drive_index;

        integer j;

        begin

            // Drive inputs before the rising edge.
            @(negedge pixel_clk);

            input_valid = drive_valid;
            pixels_in = drive_pixels;
            threshold = drive_threshold;
            invert = drive_invert;

            @(posedge pixel_clk);

            // Advance the independent reference.
            for (j = 3; j > 0; j = j - 1) begin

                expected_valid[j] =
                    expected_valid[j-1];

                expected_magnitude[j] =
                    expected_magnitude[j-1];

                expected_edge[j] =
                    expected_edge[j-1];

                expected_index[j] =
                    expected_index[j-1];

            end

            expected_valid[0] = drive_valid;
            expected_magnitude[0] = drive_magnitude;
            expected_edge[0] = drive_edge;
            expected_index[0] = drive_index;

            if (drive_valid)
                inputs_sent = inputs_sent + 1;

            // Wait for RTL registers to update.
            #1;

            // Verify Stage 3 valid synchronization.
            if (dut.valid_s3 !== expected_valid[2])
                valid_errors = valid_errors + 1;

            // Verify Stage 3 Sobel magnitude.
            if (expected_valid[2]) begin

                magnitude_checks =
                    magnitude_checks + 1;

                if (dut.magnitude_s3 !==
                    expected_magnitude[2]) begin

                    magnitude_errors =
                        magnitude_errors + 1;

                    if (magnitude_errors <= 10)
                        $display(
                            "MAGNITUDE FAIL: test=%0d actual=%0d expected=%0d",
                            expected_index[2],
                            dut.magnitude_s3,
                            expected_magnitude[2]
                        );

                end
            end

            // Verify Stage 4 valid synchronization.
            if (output_valid !== expected_valid[3])
                valid_errors = valid_errors + 1;

            // Verify the final thresholded pixel.
            if (expected_valid[3]) begin

                output_checks = output_checks + 1;

                if (edge_pixel !==
                    expected_edge[3]) begin

                    pixel_errors = pixel_errors + 1;

                    if (pixel_errors <= 10)
                        $display(
                            "PIXEL FAIL: test=%0d actual=%0d expected=%0d",
                            expected_index[3],
                            edge_pixel,
                            expected_edge[3]
                        );

                end

            end else begin

                // Invalid cycles should output zero.
                if (edge_pixel !== 8'h00)
                    invalid_pixel_errors =
                        invalid_pixel_errors + 1;

            end
        end

    endtask

    initial begin

        reset = 1;
        input_valid = 0;
        pixels_in = 0;
        threshold = 0;
        invert = 0;

        expected_valid = 0;

        inputs_sent = 0;
        magnitude_checks = 0;
        output_checks = 0;

        magnitude_errors = 0;
        pixel_errors = 0;
        valid_errors = 0;
        invalid_pixel_errors = 0;
        total_errors = 0;

        for (i = 0; i < 4; i = i + 1) begin
            expected_magnitude[i] = 0;
            expected_edge[i] = 0;
            expected_index[i] = -1;
        end

        // Try the portable relative path first.
        vector_file = $fopen(
            "sobel_test_vectors.txt", "r"
        );


        if (vector_file == 0)
            $fatal(1, "Cannot open Sobel test vectors");

        $display("======================================");
        $display("ECE 351 - Independent Sobel RTL Test");
        $display("C Reference vs Four-Stage Sobel ALU");
        $display("======================================");

        // Reset the hardware pipeline.
        repeat (5) @(negedge pixel_clk);

        reset = 0;

        // Read and execute all C-generated vectors.
        for (test_index = 0;
             test_index < NUM_TESTS;
             test_index = test_index + 1) begin

            scan_result = $fscanf(
                vector_file,
                "%h %h %d %h %h",
                vector_pixels,
                vector_threshold,
                vector_invert,
                vector_magnitude,
                vector_edge
            );

            if (scan_result != 5)
                $fatal(
                    1,
                    "Invalid vector at index %0d",
                    test_index
                );

            step_pipeline(
                1'b1,
                vector_pixels,
                vector_threshold,
                vector_invert,
                vector_magnitude,
                vector_edge,
                test_index
            );

            // Insert an invalid cycle periodically.
            // This verifies gaps in the pixel stream.
            if (test_index % 16 == 15)
                step_pipeline(
                    1'b0,
                    72'd0,
                    8'd0,
                    1'b0,
                    12'd0,
                    8'd0,
                    -1
                );

        end

        // Reject unexpected additional vectors.
        if ($fscanf(vector_file, "%s",
                    extra_token) == 1)
            $fatal(1, "Unexpected extra test vectors");

        $fclose(vector_file);

        // Drain all remaining pipeline stages.
        repeat (8)
            step_pipeline(
                1'b0,
                72'd0,
                8'd0,
                1'b0,
                12'd0,
                8'd0,
                -1
            );

        total_errors =
            magnitude_errors +
            pixel_errors +
            valid_errors +
            invalid_pixel_errors;

        $display("");
        $display("======================================");
        $display("INDEPENDENT SOBEL VERIFICATION SUMMARY");
        $display("======================================");

        $display("Inputs sent:          %0d",
                 inputs_sent);

        $display("Magnitude checks:     %0d",
                 magnitude_checks);

        $display("Output pixel checks:  %0d",
                 output_checks);

        $display("Magnitude errors:     %0d",
                 magnitude_errors);

        $display("Pixel errors:         %0d",
                 pixel_errors);

        $display("Valid timing errors:  %0d",
                 valid_errors);

        $display("Invalid pixel errors: %0d",
                 invalid_pixel_errors);

        $display("Total errors:         %0d",
                 total_errors);

        if (inputs_sent == NUM_TESTS &&
            magnitude_checks == NUM_TESTS &&
            output_checks == NUM_TESTS &&
            total_errors == 0)

            $display("RESULT: PASS");

        else
            $fatal(1, "RESULT: FAIL");

        $display("======================================");

        $finish;

    end

    // Simulation timeout protection.
    initial begin
        #1000000;
        $fatal(1, "Simulation timeout");
    end

endmodule
