# Verification

The repository has two independent test layers: Python unit tests for the host
tool and Icarus Verilog testbenches for the RTL. Neither needs a board, a
proprietary simulator or a RISC-V toolchain.

## Test targets

| Command | What it runs |
| ------- | ------------ |
| `make test` | `tools/bin2hex.py` unit tests (18 cases) |
| `make lint` | Icarus Verilog elaboration of the SoC with warnings enabled |
| `make sim` | `tb_timer`, `tb_uart_tx`, `tb_bram` and `tb_top` |
| `make check` | all of the above |
| `make hex BIN=...` | convert a firmware image into `hw/rtl/firmware.hex` |

## Testbenches

### `hw/sim/tb_timer.v`

Drives the timer through its byte-bus interface and checks:

- the prescaler divides the clock by four,
- the counter advances at the expected rate,
- a latched snapshot does not change while the counter runs,
- a zero prescaler advances every clock,
- a write to the control register clears the counter.

### `hw/sim/tb_uart_tx.v`

Configures a divisor of four clocks per bit, sends `0xA5`, samples the line in
the middle of every bit and checks the start bit, all eight data bits (LSB first)
and the stop bit. It also checks that `tx_busy` is asserted during the frame and
cleared afterwards.

### `hw/sim/tb_bram.v`

Instantiates a small RAM, writes full words and individual byte lanes, and checks
the write-enable gate. This covers the byte-lane mask used by byte and half-word
stores.

### `hw/sim/tb_top.v`

End-to-end boot test:

1. Loads `hw/rtl/firmware.hex` into the block RAM.
2. Releases reset and waits for the first UART start bit.
3. Decodes bytes at 115200 baud.
4. Checks that the output begins with `Up Time` and prints the captured text.

This exercises the VexRiscv core, the instruction/data bus arbitration, the block
RAM, the external byte bus and the UART in one simulation. It catches integration
mistakes that the unit testbenches cannot, such as an off-by-one response cycle or
a wrong byte-lane mask.
