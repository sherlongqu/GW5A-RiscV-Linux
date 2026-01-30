# FAQ

### Why RV32EC instead of RV32IMAC?

The reduced register file and the compressed instruction set keep the core small,
which leaves room for the JTAG debug module on a GW5A-25. The project is about
bring-up and debug visibility first; the `M` and `A` extensions can be enabled in
the generator when a larger device is available.

### Why does the core not boot Linux?

Linux needs an MMU, supervisor mode, atomics, a memory controller and more RAM
than the 16 KiB block RAM provides. The current design stops deliberately before
those features. See [the roadmap](roadmap.md) for the planned path.

### The UART prints nothing. What should I check?

1. Confirm that the bitstream was built after `hw/rtl/firmware.hex` was updated.
2. Confirm that the UART adapter is connected to `tx_p` (pin `C3`) and GND.
3. Confirm 115200 8N1 and a 3.3 V adapter.
4. Check that `rst` is low and `debug_rst` is not held high.

The prebuilt image prints `Up Time: ...` once per second at 115200 baud.

### The UART output is garbled.

The baud divisor must match the system clock. At 50 MHz, 115200 baud needs a
divisor of 434. If the board clock is not 50 MHz, recompute it with
`divisor = f_clk / baud`.

### Can I use a different FPGA?

Yes, but the device, the pin constraints and the clock constraint are
board-specific. See [porting](porting.md). The RTL itself only assumes a single
clock and 3.3 V I/O.

### Why is there no UART receiver?

The transmitter is enough to observe firmware behaviour and it keeps the
peripheral small. The register map reserves the address space for an RX path, and
the roadmap includes adding one.

### Why does `tools/bin2hex.py` swap bytes?

The block RAM is initialized with `$readmemh`, which reads one 32-bit word per
line. The firmware `.bin` is little-endian, so the four bytes of each word must be
reversed before they are printed as a word. Without the swap the CPU fetches
byte-swapped instructions.

### Why is the firmware checked in as a hex file?

`hw/rtl/firmware.hex` is a prebuilt demo image so that a fresh checkout boots without
a RISC-V toolchain. Rebuild it with `scripts/package_firmware.sh` after changing
the firmware.

### How do I run the tests?

```bash
make check
```

This runs the Python unit tests, the RTL lint and all four testbenches. It needs
Python 3.9+ and Icarus Verilog 11+; no board and no proprietary tools are
required.

### Why are there two Segger Embedded Studio projects?

One targets J-Link with RTT output, the other targets OpenOCD with semihosting.
Both use the same drivers in `sw/common`, so the firmware logic stays shared.

### Is the generated VexRiscv Verilog editable?

No. Change `scala/GenLAKKA_micro_dbg.scala` and regenerate it with
`scripts/regenerate_core.sh`, then review the diff and rerun the tests.
