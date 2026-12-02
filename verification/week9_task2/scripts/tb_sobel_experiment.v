
`timescale 1ns / 1ps

// ECE 351 - Week 9 Task 1
// Independent downstream window and border verification.
// No existing hardware RTL is modified.

module tb_sobel_experiment;

    localparam WIDTH = 320;
    localparam HEIGHT = 240;
    localparam TOTAL = WIDTH * HEIGHT;
    localparam EXPECTED_WINDOWS = TOTAL - 2*WIDTH - 2;
    localparam EXPECTED_INTERIOR = (WIDTH-2)*(HEIGHT-2);
    localparam EXPECTED_BORDERS =
        EXPECTED_WINDOWS - EXPECTED_INTERIOR;

    reg clk = 0;
    reg reset = 1;
    reg start = 0;
    reg continuous_mode = 0;
    reg [7:0] threshold = 50;
    reg invert = 0;

    wire [7:0] edge_pixel_out;
    wire pixel_valid_out;
    wire frame_done;

    reg [7:0] image [0:TOTAL-1];
    reg [7:0] reference [0:TOTAL-1];

    // Independent coordinate tracking registers.
    integer reader_tags [0:3];
    integer alu_tags [0:3];

    integer input_count = 0;
    integer window_count = 0;
    integer output_count = 0;
    integer interior_count = 0;
    integer border_count = 0;

    integer reader_errors = 0;
    integer window_errors = 0;
    integer border_errors = 0;
    integer clamp_errors = 0;
    integer pixel_errors = 0;
    integer timing_errors = 0;
    integer position_errors = 0;

    integer first_center = -1;
    integer last_center = -1;

    integer center;
    integer x;
    integer y;
    integer i;
    integer j;
    integer file_handle;
    integer read_status;
    integer pixel_value;

    reg expected_border;
    reg [71:0] expected_window;

    always #5 clk = ~clk;

    // Export actual RTL output pixels for Task 2.
    integer export_file;
    integer exported_pixels = 0;

    initial begin
        export_file = $fopen("rtl_output.txt", "w");

        if (export_file == 0)
            $fatal(1, "Cannot open RTL output file");
    end

    always @(posedge clk) begin
        if (!reset && pixel_valid_out) begin
            $fdisplay(export_file, "%0d", edge_pixel_out);

            exported_pixels = exported_pixels + 1;
        end
    end



    // Independent performance measurement.
    integer cycle_count = 0;

    integer first_input_cycle = -1;
    integer last_input_cycle = -1;

    integer first_window_cycle = -1;
    integer last_window_cycle = -1;

    integer first_output_cycle = -1;
    integer last_output_cycle = -1;

    integer frame_done_cycle = -1;
    integer output_gap_cycles = 0;

    always @(posedge clk) begin

        if (!reset) begin

            cycle_count = cycle_count + 1;

            if (dut.u_datapath.fsm_valid_out) begin

                if (first_input_cycle == -1)
                    first_input_cycle = cycle_count;

                last_input_cycle = cycle_count;

            end

            if (dut.window_valid) begin

                if (first_window_cycle == -1)
                    first_window_cycle = cycle_count;

                last_window_cycle = cycle_count;

            end

            if (pixel_valid_out) begin

                if (first_output_cycle == -1)
                    first_output_cycle = cycle_count;

                if (last_output_cycle != -1)
                    output_gap_cycles =
                        output_gap_cycles +
                        cycle_count -
                        last_output_cycle - 1;

                last_output_cycle = cycle_count;

            end

            if (frame_done && frame_done_cycle == -1)
                frame_done_cycle = cycle_count;

        end
    end



    top_image_processor dut (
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

    // Observe registered signals before each clock
    // edge updates the downstream pipeline.
    always @(posedge clk) begin

        if (reset) begin

            for (i = 0; i < 4; i = i + 1) begin
                reader_tags[i] <= -1;
                alu_tags[i] <= -1;
            end

        end else begin

            // Track reader input positions.
            reader_tags[0] <= -1;

            if (dut.u_datapath.fsm_valid_out) begin

                reader_tags[0] <= input_count;

                if (input_count >= TOTAL)
                    reader_errors = reader_errors + 1;
                else if (
                    dut.u_datapath.fsm_pixel_out
                        !== image[input_count] ||
                    dut.u_datapath.fsm_x_coord
                        !== (input_count % WIDTH) ||
                    dut.u_datapath.fsm_y_coord
                        !== (input_count / WIDTH)
                )
                    reader_errors = reader_errors + 1;

                input_count = input_count + 1;

            end

            for (i = 1; i < 4; i = i + 1)
                reader_tags[i] <= reader_tags[i-1];

            // Expected window-valid timing:
            // line buffer plus sliding-window stages.
            if (dut.window_valid !==
                ((reader_tags[3] >= 2*WIDTH+2) &&
                 (reader_tags[3] < TOTAL)))
                timing_errors = timing_errors + 1;

            alu_tags[0] <= -1;

            if (reader_tags[3] >= 2*WIDTH+2 &&
                reader_tags[3] < TOTAL)
                alu_tags[0] <= reader_tags[3] - WIDTH - 1;

            // Verify the nine-pixel neighborhood.
            if (dut.window_valid) begin

                window_count = window_count + 1;

                center = reader_tags[3] - WIDTH - 1;

                if (reader_tags[3] < 2*WIDTH+2 ||
                    reader_tags[3] >= TOTAL) begin

                    position_errors = position_errors + 1;

                end else begin

                    x = center % WIDTH;
                    y = center / WIDTH;

                    expected_border =
                        (x == 0) ||
                        (x == WIDTH-1) ||
                        (y == 0) ||
                        (y == HEIGHT-1);

                    if (dut.is_border_win !== expected_border)
                        border_errors = border_errors + 1;

                    if (expected_border) begin

                        border_count = border_count + 1;

                    end else begin

                        interior_count = interior_count + 1;

                        expected_window = {
                            image[center-WIDTH-1],
                            image[center-WIDTH],
                            image[center-WIDTH+1],
                            image[center-1],
                            image[center],
                            image[center+1],
                            image[center+WIDTH-1],
                            image[center+WIDTH],
                            image[center+WIDTH+1]
                        };

                        if (dut.window_bus_72
                            !== expected_window)
                            window_errors = window_errors + 1;

                    end
                end
            end

            // Track center positions through the ALU.
            for (i = 1; i < 4; i = i + 1)
                alu_tags[i] <= alu_tags[i-1];

            if (pixel_valid_out !== (alu_tags[3] >= 0))
                timing_errors = timing_errors + 1;

            // Verify final output against C reference.
            if (pixel_valid_out) begin

                center = alu_tags[3];

                if (output_count == 0)
                    first_center = center;

                last_center = center;

                if (center != WIDTH+1+output_count)
                    position_errors = position_errors + 1;

                if (center >= 0 && center < TOTAL) begin

                    x = center % WIDTH;
                    y = center / WIDTH;

                    if (edge_pixel_out !== reference[center])
                        pixel_errors = pixel_errors + 1;

                    if ((x == 0 || x == WIDTH-1 ||
                         y == 0 || y == HEIGHT-1) &&
                         edge_pixel_out !== 8'h00)
                        clamp_errors = clamp_errors + 1;

                end else begin

                    position_errors = position_errors + 1;

                end

                output_count = output_count + 1;

            end
        end
    end

    initial begin

        
        // Read control settings from simulation arguments.
        if (!$value$plusargs("THRESHOLD=%d", threshold))
            $fatal(1, "Missing threshold argument");

        if (!$value$plusargs("INVERT=%d", invert))
            $fatal(1, "Missing inversion argument");

        $display("Threshold: %0d", threshold);
        $display("Inversion: %0d", invert);

        $readmemh("image_data.mem", image);


        file_handle = $fopen("sobel_expected.txt", "r");

        if (file_handle == 0)
            $fatal(1, "Cannot open reference image");

        for (j = 0; j < TOTAL; j = j + 1) begin

            read_status = $fscanf(
                file_handle, "%d", pixel_value
            );

            if (read_status != 1)
                $fatal(1, "Reference image incomplete");

            if (pixel_value != 0 && pixel_value != 255)
                $fatal(1, "Invalid reference pixel");

            reference[j] = pixel_value;

        end

        $fclose(file_handle);

        repeat (5) @(negedge clk);
        reset = 0;

        repeat (2) @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        wait (frame_done === 1'b1);

        repeat (20) @(negedge clk);

        $display("======================================");
        
        $display("");
        $display("======================================");
        
        $fclose(export_file);

        $display("Exported RTL pixels: %0d",
                 exported_pixels);

        if (exported_pixels != 76158)
            $fatal(1, "Unexpected exported pixel count");

        $display("PIPELINE PERFORMANCE SUMMARY");
        $display("======================================");

        $display("Clock period: 10 ns");

        $display("First input cycle: %0d",
                 first_input_cycle);

        $display("Last input cycle: %0d",
                 last_input_cycle);

        $display("First window cycle: %0d",
                 first_window_cycle);

        $display("Last window cycle: %0d",
                 last_window_cycle);

        $display("First output cycle: %0d",
                 first_output_cycle);

        $display("Last output cycle: %0d",
                 last_output_cycle);

        $display("Frame done cycle: %0d",
                 frame_done_cycle);

        $display("Startup latency cycles: %0d",
                 first_output_cycle -
                 first_input_cycle);

        $display("Window-to-output cycles: %0d",
                 first_output_cycle -
                 first_window_cycle);

        $display("Input-to-last-output cycles: %0d",
                 last_output_cycle -
                 first_input_cycle + 1);

        $display("Output stream cycles: %0d",
                 last_output_cycle -
                 first_output_cycle + 1);

        $display("Output gap cycles: %0d",
                 output_gap_cycles);

        $display("======================================");


$display("DOWNSTREAM VERIFICATION SUMMARY");
        $display("======================================");

        $display("Input pixels: %0d", input_count);
        $display("Valid windows: %0d", window_count);
        $display("Interior windows: %0d", interior_count);
        $display("Border windows: %0d", border_count);
        $display("Output pixels: %0d", output_count);

        $display("First center index: %0d", first_center);
        $display("Last center index: %0d", last_center);

        $display("Reader errors: %0d", reader_errors);
        $display("Window errors: %0d", window_errors);
        $display("Border flag errors: %0d", border_errors);
        $display("Border clamp errors: %0d", clamp_errors);
        $display("Output pixel errors: %0d", pixel_errors);
        $display("Timing errors: %0d", timing_errors);
        $display("Position errors: %0d", position_errors);

        $display("Missing positions: %0d",
                 TOTAL-output_count);

        if (
            input_count == TOTAL &&
            window_count == EXPECTED_WINDOWS &&
            interior_count == EXPECTED_INTERIOR &&
            border_count == EXPECTED_BORDERS &&
            output_count == EXPECTED_WINDOWS &&
            reader_errors == 0 &&
            window_errors == 0 &&
            border_errors == 0 &&
            clamp_errors == 0 &&
            pixel_errors == 0 &&
            timing_errors == 0 &&
            position_errors == 0
        )
            $display("DOWNSTREAM RESULT: PASS");
        else
            $fatal(1, "DOWNSTREAM RESULT: FAIL");

        $display("Full-frame coverage evaluated separately.");
        $display("======================================");

        $finish;

    end

    initial begin
        #2000000;
        $fatal(1, "Simulation timeout");
    end

endmodule
