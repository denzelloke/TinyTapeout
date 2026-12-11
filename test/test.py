"""External-pin smoke test: runs against RTL and the GF180 gate-level netlist."""
import cocotb
from cocotb.triggers import Timer, RisingEdge

@cocotb.test(timeout_time=300, timeout_unit="ms")
async def lcd_startup(dut):
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await Timer(1, unit="us")
    assert int(dut.uio_oe.value) == 0x1f
    assert int(dut.uio_out.value) & 0x15 == 0x04
    dut.rst_n.value = 1
    # 2 reset waits precede the first byte; simulation clk is 25 MHz.
    await Timer(268, unit="ms")
    assert int(dut.uo_out.value) == 0x49
    # Wait for SPI edges through the bundled output, allowing gate delays.
    value = 0
    previous = int(dut.uio_out.value) & 1
    bits = 0
    while bits < 8:
        await RisingEdge(dut.clk)
        await Timer(10, unit="ns")
        pins = int(dut.uio_out.value)
        if pins & 1 and not previous:
            assert pins & 0x14 == 0x10  # CS low, RESET released
            assert not pins & 8         # command
            value = (value << 1) | ((pins >> 1) & 1)
            bits += 1
        previous = pins & 1
    assert value == 0x01  # software reset, MSB first
    dut.rst_n.value = 0
    await Timer(1, unit="us")
    assert int(dut.uio_out.value) & 0x15 == 0x04
