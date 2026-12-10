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

Set x1 with in0 and x2 with in1. The 7-segment display shows the XOR result as `0` or `1`.
The network output zhc is also available on uio[7:0] as an 8-bit fraction: zhc = uio / 128
(zhc[10:3]; saturates at 255).

| x1 (in0) | x2 (in1) | Display | uio (zhc) |
|----------|----------|---------|-----------|
| 0 | 0 | `0` | 27 (0.211) |
| 0 | 1 | `1` | 96 (0.750) |
| 1 | 0 | `1` | 92 (0.719) |
| 1 | 1 | `0` | 40 (0.313) |

| Signal | Pins |
|--------|------|
| x1, x2 | in0, in1 |
| 7-segment display | out0..out6 = segments a..g |
| zhc (8-bit) | uio7..uio0 (outputs) |

No clock is needed (purely combinational).

## External hardware

None. Uses the DIP switches and 7-segment display on the Tiny Tapeout demo board.
