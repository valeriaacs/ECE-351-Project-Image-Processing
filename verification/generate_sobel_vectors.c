/*
 * ECE 351 - Independent Sobel Test Vector Generator
 * Week 8 - Software-to-RTL Verification
 *
 * Generates repeatable test vectors using the
 * verified C Sobel reference model.
 */

#include <stdio.h>
#include <stdint.h>

/* Functions from sobel_reference.c. */
extern int sobel_magnitude(const uint8_t p[9]);

extern uint8_t sobel_edge(const uint8_t p[9],
                          uint8_t threshold,
                          int invert,
                          int is_border);

#define NUM_TESTS 1024

/* Fixed seed for repeatable verification. */
static uint32_t rng_state = 123456789u;

/* Generate a repeatable pseudo-random byte. */
static uint8_t random_byte(void)
{
    rng_state = rng_state * 1664525u + 1013904223u;

    return (uint8_t)(rng_state >> 24);
}

int main(void)
{
    for (int test = 0; test < NUM_TESTS; test++) {

        uint8_t pixels[9];

        /* Generate a random 3x3 pixel neighborhood. */
        for (int i = 0; i < 9; i++)
            pixels[i] = random_byte();

        uint8_t threshold = random_byte();

        int invert = test % 2;

        int magnitude = sobel_magnitude(pixels);

        /* Include thresholds near decision boundaries. */
        if (test % 4 == 0)
            threshold = (uint8_t)(magnitude / 8);

        else if (test % 4 == 1)
            threshold = (uint8_t)(magnitude / 8 + 1);

        /* Calculate the expected hardware output. */
        uint8_t expected = sobel_edge(
            pixels,
            threshold,
            invert,
            0
        );

        /* Export nine packed grayscale pixels. */
        for (int i = 0; i < 9; i++)
            printf("%02x", (unsigned int)pixels[i]);

        /* Export threshold, inversion and expected results. */
        printf(" %02x %d %03x %02x\n",
               (unsigned int)threshold,
               invert,
               (unsigned int)magnitude,
               (unsigned int)expected);
    }

    return 0;
}

