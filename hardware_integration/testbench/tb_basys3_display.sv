`timescale 1ns / 1ps

module tb_basys3_display;

    reg clk = 0;
    reg reset = 1;
    reg [15:0] sw = 16'h8032;

    wire [3:0] vgaRed;
    wire [3:0] vgaGreen;
    wire [3:0] vgaBlue;
    wire Hsync;
    wire Vsync;

    reg [7:0] expected [0:76799];

    integer file_handle;
    integer read_status;
    integer pixel_value;
    integer i;
    integer x;
    integer y;
    integer index;

    integer active_pixels = 0;
    integer blanking_pixels = 0;
    integer white_pixels = 0;
    integer rgb_errors = 0;
    integer blanking_errors = 0;
    integer sync_errors = 0;
    integer coordinate_errors = 0;
    integer timing_errors = 0;

    reg [3:0] expected_rgb;
    reg expected_hsync;
    reg expected_vsync;

    time last_tick;

    always #5 clk = ~clk;

    top_basys3 dut (
        .clk(clk),
        .reset(reset),
        .sw(sw),
        .vgaRed(vgaRed),
        .vgaGreen(vgaGreen),
        .vgaBlue(vgaBlue),
        .Hsync(Hsync),
        .Vsync(Vsync)
    );

    initial begin

        file_handle = $fopen(
            "sobel_expected.txt",
            "r"
        );

        if (file_handle == 0)
            $fatal(1, "Cannot open reference image");

        for (i = 0; i < 76800; i = i + 1) begin
            read_status = $fscanf(
                file_handle, "%d", pixel_value
            );

            if (read_status != 1)
                $fatal(1, "Incomplete reference image");

            if (pixel_value != 0 && pixel_value != 255)
                $fatal(1, "Invalid reference pixel");

            expected[i] = pixel_value;
        end

        $fclose(file_handle);

        repeat (10) @(negedge clk);
        reset = 0;

        $display("Starting integrated image processing");

        wait (dut.frame_ready === 1'b1);

        $display("PASS: Processed frame buffer ready");
        $display("Beginning complete VGA frame test");

        // Wait for the beginning of a VGA frame.
        do begin
            @(posedge clk);
        end while (!(dut.pixel_tick === 1'b1 &&
                     dut.pixel_x == 0 &&
                     dut.pixel_y == 0));

        // Verify every position in an 800x525 VGA frame.
        for (i = 0; i < 420000; i = i + 1) begin

            x = i % 800;
            y = i / 800;

            if (i > 0 && ($time - last_tick != 40))
                timing_errors = timing_errors + 1;

            last_tick = $time;

            if (dut.pixel_x !== x ||
                dut.pixel_y !== y)
                coordinate_errors =
                    coordinate_errors + 1;

            expected_hsync =
                !(x >= 656 && x < 752);

            expected_vsync =
                !(y >= 490 && y < 492);

            expected_rgb = 4'h0;

            if (x < 640 && y < 480) begin

                index = (y / 2) * 320 + (x / 2);

                if (expected[index] == 255)
                    expected_rgb = 4'hF;

            end

            // Allow registered outputs to update.
            #1;

            if (Hsync !== expected_hsync ||
                Vsync !== expected_vsync)
                sync_errors = sync_errors + 1;

            if (x < 640 && y < 480) begin

                active_pixels = active_pixels + 1;

                if (vgaRed !== expected_rgb ||
                    vgaGreen !== expected_rgb ||
                    vgaBlue !== expected_rgb)
                    rgb_errors = rgb_errors + 1;

                if ({vgaRed, vgaGreen, vgaBlue}
                    === 12'hFFF)
                    white_pixels = white_pixels + 1;

            end else begin

                blanking_pixels = blanking_pixels + 1;

                if ({vgaRed, vgaGreen, vgaBlue}
                    !== 12'h000)
                    blanking_errors =
                        blanking_errors + 1;

            end

            if (i < 419999) begin
                do begin
                    @(posedge clk);
                end while (dut.pixel_tick !== 1'b1);
            end

        end

        $display("====================================");
        $display("FINAL BASYS 3 DISPLAY VERIFICATION");
        $display("====================================");
        $display("Active pixels: %0d", active_pixels);
        $display("Blanking pixels: %0d", blanking_pixels);
        $display("White pixels: %0d", white_pixels);
        $display("RGB errors: %0d", rgb_errors);
        $display("Blanking errors: %0d", blanking_errors);
        $display("Sync errors: %0d", sync_errors);
        $display("Coordinate errors: %0d", coordinate_errors);
        $display("Timing errors: %0d", timing_errors);

        if (active_pixels == 307200 &&
            blanking_pixels == 112800 &&
            white_pixels == 33812 &&
            rgb_errors == 0 &&
            blanking_errors == 0 &&
            sync_errors == 0 &&
            coordinate_errors == 0 &&
            timing_errors == 0) begin

            $display("DISPLAY RESULT: PASS");
            $finish;

        end else begin
            $fatal(1, "DISPLAY RESULT: FAIL");
        end
    end

    initial begin
        #40000000;
        $fatal(1, "DISPLAY RESULT: FAIL - Timeout");
    end

endmodule
