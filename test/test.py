# SPDX-FileCopyrightText: © 2026 vedaalexandra
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


def zhc_value(dut):
    raw = ((int(dut.uo_out.value) >> 1) << 7) | (int(dut.uio_out.value) & 0x7F)
    if raw & (1 << 13):
        raw -= 1 << 14
    return raw / 1024.0  # Q3.10


@cocotb.test()
async def test_xor_nn(dut):
    dut._log.info("Start")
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
            z = zhc_value(dut)
            xor_bit = int(dut.uo_out.value) & 1
            dut._log.info(f"x1={x1} x2={x2}: zhc={z:.4f} XOR out={xor_bit}")
            assert xor_bit == (x1 ^ x2), f"x1={x1} x2={x2}: expected {x1 ^ x2}, got {xor_bit}"
            assert int(dut.uio_oe.value) == 0x7F
