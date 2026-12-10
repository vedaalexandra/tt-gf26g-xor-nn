## How it works

A 2-2-1 multilayer perceptron that computes XOR, implemented from T. H. Teo,
"A Quick Understanding of Artificial Neural Network in Preparation for Integrated
Circuits Design" (Listing 7).

- Layer 1: because x1 and x2 are single bits, each weight multiply is a multiplexer.
  Two 3-input adders form y1, y2 and a piecewise-linear sigmoid (0.5 + y/8, clamped)
  gives xh1, xh2 in Q2.5.
- Layer 2: two 8x6-bit signed multipliers (xh x wh), a 3-input adder, and a second
  approximate sigmoid give the output zhc in Q3.10.
- The XOR decision is zhc > 0.6.

Weights and biases (Q3.2): w1 = 3.50, w2 = 6.25, w3 = 3.75, w4 = 7.50, b1 = -5.50,
b2 = -2.75, wh1 = -8.00, wh2 = 7.75, bh = -3.50.
Note: the paper's listing encodes bh as 6'b110100, which is -3.00 in Q3.2; this design
uses 6'b110010 (-3.50).

| x1 | x2 | zhc | XOR out |
|----|----|-----|---------|
| 0 | 0 | 0.214 | 0 |
| 0 | 1 | 0.750 | 1 |
| 1 | 0 | 0.721 | 1 |
| 1 | 1 | 0.313 | 0 |

## How to test

Set x1 with switch in0 and x2 with in1. out0 shows the XOR result (segment A of the
7-segment display). The full 14-bit zhc (Q3.10) is on out7..out1 (bits 13..7) and
uio6..uio0 (bits 6..0).

## External hardware

None for the XOR result. A logic analyzer on the outputs shows the full zhc value.
