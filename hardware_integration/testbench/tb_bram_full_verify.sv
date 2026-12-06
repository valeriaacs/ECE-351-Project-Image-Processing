`timescale 1ns / 1ps

module tb_bram_full_verify;

    localparam W = 320;
    localparam H = 240;
    localparam N = W * H;

    reg clk = 0;
    reg reset = 1;
    reg start = 0;

    wire [16:0] addr;
    wire bram_en;
    wire [7:0] douta;
    wire [7:0] pixel_out;
    wire [8:0] x_coord;
    wire [7:0] y_coord;
    wire is_border;
    wire valid_out;
    wire done;

    reg [7:0] expected [0:N-1];

    integer count = 0;
    integer pixel_errors = 0;
    integer coord_errors = 0;
    integer border_errors = 0;
    integer completion_errors = 0;
    integer tail = -1;

    always #5 clk = ~clk;

    bram_image_wrapper u_bram (
        .clk(clk),
        .ena(bram_en),
        .wea(1'b0),
        .addra(addr),
        .dina(8'h00),
        .douta(douta)
    );

    bram_reader_fsm u_reader (
        .clk(clk),
        .reset(reset),
        .start(start),
        .continuous_mode(1'b0),
        .pixel_in(douta),
        .addr(addr),
        .bram_en(bram_en),
        .pixel_out(pixel_out),
        .x_coord(x_coord),
        .y_coord(y_coord),
        .is_border(is_border),
        .valid_out(valid_out),
        .done(done)
    );

    initial begin
        $readmemh(
            "reference_pixels.mem",
            expected
        );

        repeat (2) @(negedge clk);
        #1 reset = 0;

        repeat (2) @(negedge clk);
        #1 start = 1;

        @(negedge clk);
        #1 start = 0;
    end

    always @(negedge clk) begin
        if (!reset) begin

            if (valid_out === 1'b1) begin

                if (count >= N) begin
                    completion_errors =
                        completion_errors + 1;
                end else begin

                    if ((^expected[count] === 1'bx) ||
                        (pixel_out !== expected[count]))
                        pixel_errors = pixel_errors + 1;

                    if ((x_coord !== (count % W)) ||
                        (y_coord !== (count / W)))
                        coord_errors = coord_errors + 1;

                    if (is_border !==
                        ((count % W == 0) ||
                         (count % W == W-1) ||
                         (count / W == 0) ||
                         (count / W == H-1)))
                        border_errors = border_errors + 1;

                end

                count = count + 1;
            end

            if ((done === 1'b1) && (tail < 0)) begin
                tail = 0;

                if (count != N)
                    completion_errors =
                        completion_errors + 1;

            end else if (tail >= 0) begin
                tail = tail + 1;
            end

            if (tail == 3) begin
                $display("================================");
                $display("FULL-FRAME BRAM VERIFICATION");
                $display("================================");
                $display("Expected pixels: %0d", N);
                $display("Received pixels: %0d", count);
                $display("Pixel errors: %0d", pixel_errors);
                $display("Coordinate errors: %0d", coord_errors);
                $display("Border errors: %0d", border_errors);
                $display("Completion errors: %0d", completion_errors);

                if ((count == N) &&
                    (pixel_errors == 0) &&
                    (coord_errors == 0) &&
                    (border_errors == 0) &&
                    (completion_errors == 0)) begin
                    $display("RESULT: PASS");
                    $finish;
                end else begin
                    $fatal(1, "RESULT: FAIL");
                end
            end
        end
    end

    initial begin
        #800000;
        $fatal(1, "RESULT: FAIL - Simulation timeout");
    end

endmodule
