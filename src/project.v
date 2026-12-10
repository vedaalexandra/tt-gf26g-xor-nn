/*
 * Copyright (c) 2026 vedaalexandra
 * SPDX-License-Identifier: Apache-2.0
 *
 * XOR neural network (2-2-1 MLP) from:
 *   T. H. Teo, "A Quick Understanding of Artificial Neural Network in
 *   Preparation for Integrated Circuits Design" (Listing 7).
 * Weights/biases quantized to Q3.2, layer-1 sigmoid output Q2.5,
 * final output zhc in Q3.10, approximate (piecewise-linear) sigmoid.
 * Module names are prefixed so they stay unique on the shared chip.
 */

`default_nettype none

// Layer 1 "multiplier": x is 1 bit, so w*x is just a multiplexer
module vedaalexandra_xnn_mux_multiplier (
    input  wire              x,
    input  wire signed [5:0] w,
    output wire signed [5:0] result
);
  assign result = x ? w : 6'b000000;
endmodule

// Layer 1 adder: three Q3.2 values -> 8-bit sum
module vedaalexandra_xnn_adder1 (
    input  wire [5:0] a, b, c,
    output wire [7:0] sum
);
  wire [7:0] a_ext = {{2{a[5]}}, a};
  wire [7:0] b_ext = {{2{b[5]}}, b};
  wire [7:0] c_ext = {{2{c[5]}}, c};
  assign sum = a_ext + b_ext + c_ext;
endmodule

// Layer 1 approximate sigmoid: 0.5 + y/8, clamped to 0..1, output Q2.5
module vedaalexandra_xnn_sigmoid_a1 (
    input  wire signed [7:0] x,
    output wire signed [7:0] zh
);
  localparam signed [7:0] ZERO = 8'b00000000;
  localparam signed [7:0] HALF = 8'b00010000;
  localparam signed [7:0] ONE  = 8'b00100000;
  wire signed [10:0] x_over_8 = {{3{x[7]}}, x[7:0]};
  assign zh = (x >= 8'sd16) ? ONE :
              (x <= -8'sd16) ? ZERO :
              {{3{HALF[7]}}, HALF} + x_over_8;
endmodule

// Layer 2 multiplier: Q2.5 (8 bit) x Q3.2 (6 bit) -> 14 bit
module vedaalexandra_xnn_fp_multiplier (
    input  wire signed [7:0]  xh,
    input  wire signed [5:0]  wh,
    output wire signed [13:0] product
);
  assign product = xh * wh;
endmodule

// Layer 2 adder: three 14-bit values -> 16-bit sum
module vedaalexandra_xnn_adder2 (
    input  wire signed [13:0] a, b, c,
    output wire signed [15:0] sum
);
  assign sum = a + b + c;
endmodule

// Layer 2 approximate sigmoid, output Q3.10
module vedaalexandra_xnn_sigmoid_a2 (
    input  wire signed [15:0] x,
    output wire signed [13:0] zhc
);
  localparam signed [15:0] POS_FOUR   = 16'sd512;
  localparam signed [15:0] NEG_FOUR   = -16'sd512;
  localparam signed [13:0] ZERO_Q3_10 = 14'b00000000000000;
  localparam signed [13:0] HALF_Q3_10 = 14'b00001000000000;
  localparam signed [13:0] ONE_Q3_10  = 14'b00010000000000;
  wire signed [13:0] x_over_8_q3_10 = x[13:0];
  wire signed [13:0] linear_output  = HALF_Q3_10 + x_over_8_q3_10;
  assign zhc = (x >= POS_FOUR) ? ONE_Q3_10 :
               (x <= NEG_FOUR) ? ZERO_Q3_10 :
               linear_output;
endmodule

// XOR neural network core (paper's xor_neural_network)
module vedaalexandra_xnn_xor_neural_network (
    input  wire               x1,
    input  wire               x2,
    output wire signed [13:0] zhc
);
  // Layer 1 weights and biases (Q3.2)
  localparam signed [5:0] w1_L1 = 6'b001110;  //  3.50
  localparam signed [5:0] w2_L1 = 6'b011001;  //  6.25
  localparam signed [5:0] w3_L1 = 6'b001111;  //  3.75
  localparam signed [5:0] w4_L1 = 6'b011110;  //  7.50
  localparam signed [5:0] b1_L1 = 6'b101010;  // -5.50
  localparam signed [5:0] b2_L1 = 6'b110101;  // -2.75
  // Layer 2 weights and bias (Q3.2)
  localparam signed [5:0] wh1_L2 = 6'b100000; // -8.00
  localparam signed [5:0] wh2_L2 = 6'b011111; //  7.75
  localparam signed [5:0] bh_L2  = 6'b110010; // -3.50 (paper listing has 6'b110100 = -3.00)

  wire signed [5:0]  x1_w1_mul_L1, x2_w3_mul_L1, x1_w2_mul_L1, x2_w4_mul_L1;
  wire signed [7:0]  y1_L1, y2_L1, xh1_L1, xh2_L1;
  wire signed [13:0] xh1_wh1_mul_L2, xh2_wh2_mul_L2;
  wire signed [15:0] yh_L2_sum;

  // Layer 1
  vedaalexandra_xnn_mux_multiplier mul1_L1 (.x(x1), .w(w1_L1), .result(x1_w1_mul_L1));
  vedaalexandra_xnn_mux_multiplier mul2_L1 (.x(x2), .w(w3_L1), .result(x2_w3_mul_L1));
  vedaalexandra_xnn_mux_multiplier mul3_L1 (.x(x1), .w(w2_L1), .result(x1_w2_mul_L1));
  vedaalexandra_xnn_mux_multiplier mul4_L1 (.x(x2), .w(w4_L1), .result(x2_w4_mul_L1));

  vedaalexandra_xnn_adder1 adder1_L1 (.a(x1_w1_mul_L1), .b(x2_w3_mul_L1), .c(b1_L1), .sum(y1_L1));
  vedaalexandra_xnn_adder1 adder2_L1 (.a(x1_w2_mul_L1), .b(x2_w4_mul_L1), .c(b2_L1), .sum(y2_L1));

  vedaalexandra_xnn_sigmoid_a1 sigmoid1_L1 (.x(y1_L1), .zh(xh1_L1));
  vedaalexandra_xnn_sigmoid_a1 sigmoid2_L1 (.x(y2_L1), .zh(xh2_L1));

  // Layer 2
  vedaalexandra_xnn_fp_multiplier mul1_L2 (.xh(xh1_L1), .wh(wh1_L2), .product(xh1_wh1_mul_L2));
  vedaalexandra_xnn_fp_multiplier mul2_L2 (.xh(xh2_L1), .wh(wh2_L2), .product(xh2_wh2_mul_L2));

  wire signed [13:0] bh_L2_extended = {{3{bh_L2[5]}}, bh_L2, 5'b00000};

  vedaalexandra_xnn_adder2 adder1_L2 (.a(xh1_wh1_mul_L2), .b(xh2_wh2_mul_L2), .c(bh_L2_extended), .sum(yh_L2_sum));

  vedaalexandra_xnn_sigmoid_a2 sigmoid1_L2 (.x(yh_L2_sum), .zhc(zhc));
endmodule

// Tiny Tapeout wrapper
module tt_um_vedaalexandra_xor_nn (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);
  wire signed [13:0] zhc;

  vedaalexandra_xnn_xor_neural_network nn (.x1(ui_in[0]), .x2(ui_in[1]), .zhc(zhc));

  // Hard decision as in the paper: threshold 0.6 (Q3.10: 0.6 * 1024 = 614)
  wire xor_out = (zhc > 14'sd614);

  // 7-segment display shows "1" or "0" (segments {g,f,e,d,c,b,a}, active high)
  wire [6:0] seg = xor_out ? 7'b0000110 : 7'b0111111;

  // Raw network output for the RP2350 / logic analyzer: zhc as an 8-bit
  // fraction (value = uio / 128, i.e. zhc[10:3]); saturates at 255 for zhc >= 1.0
  wire [7:0] zhc_u8 = zhc[13] ? 8'd0 : (|zhc[12:11] ? 8'd255 : zhc[10:3]);

  assign uo_out  = {1'b0, seg};
  assign uio_out = zhc_u8;
  assign uio_oe  = 8'b11111111;

  wire _unused = &{ena, clk, rst_n, ui_in[7:2], uio_in, zhc[2:0], 1'b0};
endmodule
