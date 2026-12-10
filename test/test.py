# SPDX-FileCopyrightText: © 2026 vedaalexandra
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

SEG_0 = 0b0111111
SEG_1 = 0b0000110
# Expected network output zhc (Q3.10) for each input, from the RTL model
ZHC = {(0, 0): 219, (1, 0): 738, (0, 1): 768, (1, 1): 320}


@cocotb.test()
async def test_xor_nn(dut):
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1

    for x1 in (0, 1):
        for x2 in (0, 1):
            dut.ui_in.value = (x2 << 1) | x1
            await ClockCycles(dut.clk, 1)
            uo = int(dut.uo_out.value)
            raw = int(dut.uio_out.value)
            dut._log.info(f"x1={x1} x2={x2}: display={'1' if uo == SEG_1 else '0' if uo == SEG_0 else bin(uo)} "
                          f"zhc~{raw / 128:.3f}")
            assert uo == (SEG_1 if x1 ^ x2 else SEG_0), f"x1={x1} x2={x2}: display {uo:08b}"
            assert raw == ZHC[(x1, x2)] >> 3, f"x1={x1} x2={x2}: raw {raw} != {ZHC[(x1, x2)] >> 3}"
            assert int(dut.uio_oe.value) == 0xFF
