# GW5A-RiscV-Linux

A small, self-contained RISC-V SoC for the Gowin **GW5A-25** FPGA (for example the
Sipeed Tang Primer 25K). The design pairs a [VexRiscv](https://github.com/SpinalHDL/VexRiscv)
**RV32EC** soft core with block RAM, a prescaled timer and an 8N1 UART, and is
intended as a clean bring-up platform for larger RISC-V experiments.

The current core has no MMU, no cache and no interrupts, so it cannot boot Linux
yet. The repository focuses on the parts that have to be correct first: a stable
bus, a reproducible build, a host-side firmware packer and simulation coverage
for every peripheral.

## What is in the box

- **VexRiscv RV32EC** core generated with SpinalHDL, including the standard
  RISC-V JTAG debug module (J-Link and OpenOCD compatible).
- **16 KiB block RAM** shared by instruction and data accesses, initialized from
  a `$readmemh` image.
- **External byte bus** at `0x8000_0000` with a timer and a UART transmitter.
- **Firmware SDK** with board definitions and timer/UART drivers.
- **Host tooling** that converts a raw `.bin` image into the word format required
  by `$readmemh`.
- **Self-checking testbenches** for the timer, the UART, the block RAM and a full SoC boot that
  decodes the UART banner produced by the prebuilt firmware.
- **Gowin EDA** project, pin constraints and timing constraints.

## Repository layout

```text
.
├── hw/
│   ├── gw5a.gprj              Gowin EDA project (GW5A-25A)
│   ├── constraints/           pin and timing constraints
│   ├── rtl/                   SoC, peripherals and generated VexRiscv core
│   │   └── firmware.hex       prebuilt demo image loaded into block RAM
│   └── sim/                   self-checking Icarus Verilog testbenches
├── sw/
│   ├── common/                board definitions, drivers, startup code
│   ├── hello_jlink/           Segger Embedded Studio project (J-Link/RTT)
│   └── hello_openocd/         Segger Embedded Studio project (OpenOCD)
├── tools/
│   ├── bin2hex.py             firmware image converter
│   └── tests/                 unit tests for the converter
├── scala/
│   └── GenLAKKA_micro_dbg.scala  VexRiscv generator configuration
├── docs/                      architecture, memory map, build, debugging, porting
├── scripts/                   helper scripts for regeneration and packaging
├── Makefile                   lint, simulate and test targets
└── vexrv.cfg                  OpenOCD JTAG configuration
```
