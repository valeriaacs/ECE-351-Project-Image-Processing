/*
 * ECE 351 - Sobel Software Reference Model
 * Week 8 - Updated Pipeline Verification
 *
 * Independent software reference for the
 * four-stage Sobel + Manhattan edge detector.
 */

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

/* Calculate the Sobel Manhattan magnitude. */
int sobel_magnitude(const uint8_t p[9])
{
    int gx;
    int gy;

    /* Horizontal Sobel gradient. */
    gx = (p[2] + 2*p[5] + p[8])
       - (p[0] + 2*p[3] + p[6]);

    /* Vertical Sobel gradient. */
    gy = (p[6] + 2*p[7] + p[8])
       - (p[0] + 2*p[1] + p[2]);

    return abs(gx) + abs(gy);
}

/* Calculate the final thresholded output pixel. */
uint8_t sobel_edge(const uint8_t p[9],
                   uint8_t threshold,
                   int invert,
                   int is_border)
{
    int magnitude = sobel_magnitude(p);

    /* Match the hardware threshold scaling. */
    int scaled_threshold = threshold * 8;

    /* Strictly greater-than comparison. */
    uint8_t output =
        (magnitude > scaled_threshold) ? 255 : 0;

    /* Optional black/white inversion. */
    if (invert)
        output = 255 - output;

    /* Match top-level border suppression. */
    if (is_border)
        output = 0;

    return output;
}

/* Verification counters. */
static int tests_passed = 0;
static int tests_failed = 0;

/* Compare calculated and expected results. */
void check(const char *name,
           int actual,
           int expected)
{
    if (actual == expected) {
        printf("PASS: %s\n", name);
        tests_passed++;
    } else {
        printf("FAIL: %s (actual=%d expected=%d)\n",
               name, actual, expected);
        tests_failed++;
    }
}

static int run_unit_tests(void)

{
    /* Uniform grayscale neighborhood. */
    const uint8_t uniform[9] = {
        50, 50, 50,
        50, 50, 50,
        50, 50, 50
    };

    /* Vertical edge. */
    const uint8_t vertical[9] = {
        0, 0, 100,
        0, 0, 100,
        0, 0, 100
    };

    /* Horizontal edge with negative Gy. */
    const uint8_t horizontal[9] = {
        100, 100, 100,
          0,   0,   0,
          0,   0,   0
    };

    /* Reversed vertical edge. */
    const uint8_t reversed[9] = {
        100, 0, 0,
        100, 0, 0,
        100, 0, 0
    };

    /* Maximum Sobel Manhattan magnitude. */
    const uint8_t maximum[9] = {
        0,   0,   0,
        0,   0, 255,
        0, 255, 255
    };

    printf("=====================================\n");
    printf("ECE 351 - Sobel Reference Model\n");
    printf("=====================================\n");

    /* Gradient magnitude tests. */
    check("Uniform magnitude",
          sobel_magnitude(uniform), 0);

    check("Vertical edge magnitude",
          sobel_magnitude(vertical), 400);

    check("Horizontal edge magnitude",
          sobel_magnitude(horizontal), 400);

    check("Reversed edge magnitude",
          sobel_magnitude(reversed), 400);

    check("Maximum magnitude",
          sobel_magnitude(maximum), 1530);

    /* Threshold comparison tests. */
    check("Uniform image, zero threshold",
          sobel_edge(uniform, 0, 0, 0), 0);

    check("Gradient above threshold",
          sobel_edge(vertical, 49, 0, 0), 255);

    check("Gradient equal to threshold",
          sobel_edge(vertical, 50, 0, 0), 0);

    check("Gradient below threshold",
          sobel_edge(vertical, 51, 0, 0), 0);

    check("Maximum gradient, threshold 191",
          sobel_edge(maximum, 191, 0, 0), 255);

    check("Maximum gradient, threshold 192",
          sobel_edge(maximum, 192, 0, 0), 0);

    check("Maximum threshold",
          sobel_edge(maximum, 255, 0, 0), 0);

    /* Inversion tests. */
    check("Invert black pixel",
          sobel_edge(uniform, 50, 1, 0), 255);

    check("Invert white pixel",
          sobel_edge(vertical, 49, 1, 0), 0);

    /* Border suppression tests. */
    check("Suppress border edge",
          sobel_edge(vertical, 49, 0, 1), 0);

    check("Suppress inverted border",
          sobel_edge(uniform, 50, 1, 1), 0);

    printf("\n=====================================\n");
    printf("SOBEL REFERENCE TEST SUMMARY\n");
    printf("=====================================\n");
    printf("Tests passed: %d\n", tests_passed);
    printf("Tests failed: %d\n", tests_failed);

    if (tests_failed == 0)
        printf("RESULT: PASS\n");
    else
        printf("RESULT: FAIL\n");

    return tests_failed != 0;
}
/* Full-frame Sobel image processing. */

#include <string.h>
#include <ctype.h>

#define IMG_WIDTH 320
#define IMG_HEIGHT 240
#define NUM_PIXELS (IMG_WIDTH * IMG_HEIGHT)

static uint8_t image[NUM_PIXELS];

/* Load hexadecimal grayscale pixels from a MEM file. */
static int load_image(const char *filename)
{
    FILE *fp = fopen(filename, "r");
    char token[128];

    if (fp == NULL) {
        perror(filename);
        return 1;
    }

    for (int i = 0; i < NUM_PIXELS; i++) {

        if (fscanf(fp, "%127s", token) != 1) {
            fprintf(stderr,
                    "Missing pixel at index %d\n", i);
            fclose(fp);
            return 1;
        }

        size_t length = strlen(token);

        if (length == 0 || length > 2) {
            fprintf(stderr,
                    "Invalid pixel at index %d\n", i);
            fclose(fp);
            return 1;
        }

        for (size_t j = 0; j < length; j++) {
            if (!isxdigit((unsigned char)token[j])) {
                fprintf(stderr,
                        "Invalid hexadecimal pixel at %d\n",
                        i);
                fclose(fp);
                return 1;
            }
        }

        image[i] = (uint8_t)strtoul(token, NULL, 16);
    }

    /* Reject extra pixels or input read errors. */
    if (fscanf(fp, "%127s", token) == 1 || ferror(fp)) {
        fprintf(stderr, "Unexpected extra data or read error\n");
        fclose(fp);
        return 1;
    }

    fclose(fp);
    return 0;
}

/* Process the complete grayscale image. */
static int process_image(const char *filename,
                         uint8_t threshold,
                         int invert)
{
    FILE *fp = fopen(filename, "w");

    int black_count = 0;
    int white_count = 0;
    int border_count = 0;
    int output_count = 0;

    if (fp == NULL) {
        perror(filename);
        return 1;
    }

    for (int y = 0; y < IMG_HEIGHT; y++) {
        for (int x = 0; x < IMG_WIDTH; x++) {

            uint8_t output;

            /* Clamp outer image boundaries to black. */
            if (x == 0 || x == IMG_WIDTH - 1 ||
                y == 0 || y == IMG_HEIGHT - 1) {

                output = 0;
                border_count++;

            } else {

                uint8_t window[9];
                int index = 0;

                /* Extract the 3x3 neighborhood. */
                for (int dy = -1; dy <= 1; dy++) {
                    for (int dx = -1; dx <= 1; dx++) {

                        window[index++] =
                            image[(y + dy) * IMG_WIDTH
                                  + (x + dx)];
                    }
                }

                /* Use our verified Sobel function. */
                output = sobel_edge(window,
                                    threshold,
                                    invert,
                                    0);
            }

            /* Export one decimal pixel per line. */
            if (fprintf(fp, "%u\n",
                        (unsigned int)output) < 0) {
                fprintf(stderr, "Output write failed\n");
                fclose(fp);
                return 1;
            }

            output_count++;

            if (output == 255)
                white_count++;
            else
                black_count++;
        }
    }

    if (fclose(fp) != 0) {
        fprintf(stderr, "Output file close failed\n");
        return 1;
    }

    printf("=====================================\n");
    printf("FULL-FRAME SOBEL REFERENCE RESULTS\n");
    printf("=====================================\n");

    printf("Image width:       %d\n", IMG_WIDTH);
    printf("Image height:      %d\n", IMG_HEIGHT);
    printf("Input pixels:      %d\n", NUM_PIXELS);
    printf("Output pixels:     %d\n", output_count);
    printf("Threshold:         %u\n",
           (unsigned int)threshold);
    printf("Scaled threshold:  %d\n", threshold * 8);
    printf("Inversion:         %d\n", invert);
    printf("Border pixels:     %d\n", border_count);
    printf("Black pixels:      %d\n", black_count);
    printf("White pixels:      %d\n", white_count);
    printf("Output file:       %s\n", filename);

    if (output_count == NUM_PIXELS &&
        black_count + white_count == NUM_PIXELS) {

        printf("RESULT: PASS\n");
        return 0;
    }

    printf("RESULT: FAIL\n");
    return 1;
}

/* Run unit tests or full-frame image processing. */
int main(int argc, char *argv[])
{
    /* Preserve the original unit-test behavior. */
    if (argc == 1)
        return run_unit_tests();

    if (argc != 5) {
        fprintf(stderr,
                "Usage: %s input.mem output.txt threshold invert\n",
                argv[0]);
        return 1;
    }

    char *end;
    long threshold = strtol(argv[3], &end, 10);

    if (end == argv[3] || *end != '\0' ||
        threshold < 0 || threshold > 255) {
        fprintf(stderr, "Threshold must be 0-255\n");
        return 1;
    }

    long invert = strtol(argv[4], &end, 10);

    if (end == argv[4] || *end != '\0' ||
        (invert != 0 && invert != 1)) {
        fprintf(stderr, "Invert must be 0 or 1\n");
        return 1;
    }

    if (strcmp(argv[1], argv[2]) == 0) {
        fprintf(stderr, "Use different input and output files\n");
        return 1;
    }

    if (load_image(argv[1]) != 0)
        return 1;

    return process_image(argv[2],
                         (uint8_t)threshold,
                         (int)invert);
}
