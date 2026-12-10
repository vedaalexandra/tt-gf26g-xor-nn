![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# XOR Neural Network (Tiny Tapeout GF26g)

Hardware 2-2-1 MLP computing XOR, from T. H. Teo, "A Quick Understanding of Artificial
Neural Network in Preparation for Integrated Circuits Design".

- [Project documentation](docs/info.md)
- Design: [src/project.v](src/project.v) (top module `tt_um_vedaalexandra_xor_nn`)
- Testbench: [test/test.py](test/test.py) (cocotb, all 4 input combinations)

Inputs: x1 = in0, x2 = in1. Output: XOR on out0; full zhc (Q3.10) on out7..out1 + uio6..uio0.

Run the test locally: `cd test && make`
