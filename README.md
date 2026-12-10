![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# XOR Neural Network (Tiny Tapeout GF26g)

Hardware 2-2-1 MLP computing XOR, from T. H. Teo, "A Quick Understanding of Artificial
Neural Network in Preparation for Integrated Circuits Design".

- [Project documentation](docs/info.md)
- Design: [src/project.v](src/project.v) (top module `tt_um_vedaalexandra_xor_nn`)
- Testbench: [test/test.py](test/test.py) (cocotb, all 4 input combinations)

Inputs: x1 = in0, x2 = in1. Output: XOR result (0/1) on the 7-segment display; network output zhc (8-bit, /128) on uio[7:0].

Run the test locally: `cd test && make`
