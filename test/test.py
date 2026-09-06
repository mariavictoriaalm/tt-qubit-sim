# SPDX-FileCopyrightText: © 2026 Vic Al
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


async def start(dut):
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())


async def reset_with(dut, in_q1, in_q2):
    dut.ena.value = 1
    dut.ui_in.value = (in_q1 & 1) | ((in_q2 & 1) << 1)
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    # 2 cycles: 1 for the synchronous init-load to occur, 1 margin for
    # cocotb's write-visibility timing at the reset/clock-edge boundary.
    await ClockCycles(dut.clk, 2)


@cocotb.test()
async def test_reset_mirrors_inputs(dut):
    """Justo tras el reset, las salidas deben reflejar ui_in[0]/ui_in[1]."""
    dut._log.info("Start")
    await start(dut)

    cases = [
        (0, 0, 0b0000),
        (1, 0, 0b0101),
        (0, 1, 0b1010),
        (1, 1, 0b1111),
    ]
    for in_q1, in_q2, expected in cases:
        await reset_with(dut, in_q1, in_q2)
        assert dut.uo_out.value == expected, (
            f"in_q1={in_q1}, in_q2={in_q2}: esperado {expected:#06b}, "
            f"obtenido {int(dut.uo_out.value):#06b}"
        )


@cocotb.test()
async def test_definite_state_is_deterministic(dut):
    """Con Qubit 1 en estado definido |1> (in_q1=1), medir repetidamente
    debe dar SIEMPRE 1, sin importar el valor del LFSR (thresh=0)."""
    dut._log.info("Start")
    await start(dut)
    await reset_with(dut, 1, 0)  # in_q1=1 -> q1_thresh = 0

    for _ in range(60):
        dut.ui_in.value = 0b1000  # pulso measure
        await ClockCycles(dut.clk, 1)
        dut.ui_in.value = 0b0000
        await ClockCycles(dut.clk, 1)
        assert dut.uo_out.value[0] == 1, "Estado definido |1> no deberia colapsar nunca a 0"


@cocotb.test()
async def test_superposition_is_roughly_50_50(dut):
    """Tras aplicar Hadamard, medir muchas veces debe dar ~50% de 0s y 1s
    (antes del arreglo, el diseño original daba ~10%/90%)."""
    dut._log.info("Start")
    await start(dut)
    await reset_with(dut, 0, 0)

    # Aplica Hadamard
    dut.ui_in.value = 0b0100
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0b0000
    await ClockCycles(dut.clk, 1)

    n_trials = 250
    ones = 0
    for _ in range(n_trials):
        dut.ui_in.value = 0b1000  # pulso measure
        await ClockCycles(dut.clk, 1)
        dut.ui_in.value = 0b0000
        await ClockCycles(dut.clk, 1)
        ones += int(dut.uo_out.value[0])

    ratio = ones / n_trials
    dut._log.info(f"Fraccion de 1s tras Hadamard: {ratio:.2%} ({ones}/{n_trials})")
    assert 0.30 < ratio < 0.70, (
        f"Se esperaba ~50% de 1s tras Hadamard, se obtuvo {ratio:.1%}"
    )
