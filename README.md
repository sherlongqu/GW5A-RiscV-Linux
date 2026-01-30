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

## Hardware

| Item | Value |
| ---- | ----- |
| FPGA | Gowin GW5A-25A (`GW5A-LV25MG121N`) |
| Core | VexRiscv RV32EC, 32-bit AHB-free simple buses |
| Debug | RISC-V JTAG debug module, 5-bit IR, ID `0x10002FFF` |
| Clock | 50 MHz system clock, 10 MHz JTAG TCK |
| RAM | 16 KiB block RAM at `0x0000_0000` |
| UART | TX only, 8N1, 115200 baud by default |
| Timer | 32-bit, 16-bit prescaler, 1 ms tick at 50 MHz |
| Resources | 2,281 LUT (10 %), 1,497 FF (7 %), 8 BRAM (15 %) |

Pin assignments are listed in [`hw/constraints/gw5a.cst`](hw/constraints/gw5a.cst).
The design uses a 50 MHz input on `E2` and exposes the UART TX pin on `C3`.

## Memory map

| Range | Device | Notes |
| ----- | ------ | ----- |
| `0x0000_0000 - 0x0000_3FFF` | Block RAM | 16 KiB, instructions and data |
| `0x8000_0000 - 0x8000_0007` | Timer | byte-wide registers |
| `0x8000_0010 - 0x8000_0013` | UART TX | byte-wide registers |

The external bus has no handshake signals. A read places the address on the bus
and the following read samples the data, so the SDK performs two byte reads with
a `nop` in between. See [`docs/memory-map.md`](docs/memory-map.md) for the full
register reference.

## Quick start

### 1. Build the bitstream

1. Open [`hw/gw5a.gprj`](hw/gw5a.gprj) in Gowin EDA (tested with V1.9.9).
2. Run **Synthesis** and **Place & Route**.
3. Program the generated bitstream onto the board.

### 2. Build and pack the firmware

1. Open [`sw/hello_jlink/hello_jlink.emProject`](sw/hello_jlink/hello_jlink.emProject)
   in Segger Embedded Studio and build the `Debug` configuration. The output is a
   `.bin` file.
2. Convert it to the block-RAM format and copy it into the hardware directory:

   ```bash
   python3 tools/bin2hex.py path/to/hello_jlink.bin -o hw/rtl/firmware.hex
   ```

3. Re-run synthesis so that the new `firmware.hex` is baked into the bitstream.

### 3. Observe the output

Connect a 3.3 V USB-UART adapter to `tx_p` (pin `C3`) and GND, open the port at
**115200 8N1** and reset the board. The firmware prints:

```text
GW5A RISC-V SoC
Up Time: 0 s
Hello
Up Time: 1 s
Hello
...
```

### 4. Debug over JTAG

J-Link:

- Connect TCK/TMS/TDI/TDO to the pins listed in the constraint file.
- Use the Segger Embedded Studio project; RTT output appears in the debug terminal.

OpenOCD:

```bash
openocd -f vexrv.cfg
```

Then connect GDB to `localhost:3333`:

```bash
riscv-none-elf-gdb path/to/hello_jlink.elf
(gdb) target remote :3333
(gdb) load
(gdb) continue
```

## Verification

The host tools and the RTL are covered by tests that do not need a board:

```bash
make test   # Python unit tests for tools/bin2hex.py
make lint   # Icarus Verilog elaboration/lint of the SoC
make sim    # timer, UART and full-SoC boot testbenches
make check  # all of the above
```

`tb_top` loads `hw/rtl/firmware.hex`, releases reset and decodes the UART output at
115200 baud. It is an end-to-end check that the core, the bus, the block RAM and
the UART work together.

GitHub Actions runs the Python tests on Python 3.11, 3.12 and 3.13, and runs the
RTL lint and simulation on Ubuntu.

## Generated files

- `hw/rtl/vexriscv.v` is generated from
  [`scala/GenLAKKA_micro_dbg.scala`](scala/GenLAKKA_micro_dbg.scala) with
  SpinalHDL/VexRiscv. Regenerate it with
  [`scripts/regenerate_core.sh`](scripts/regenerate_core.sh) instead of editing it
  by hand.
- `hw/rtl/firmware.hex` is a prebuilt demo image. It is checked in so the project
  boots out of the box; rebuild it after changing the firmware.

## Documentation

- [Architecture](docs/architecture.md)
- [Memory map and register reference](docs/memory-map.md)
- [Build, program and debug](docs/build-and-flash.md)
- [Hardware integration](docs/hardware.md)
- [Debugging notes](docs/debugging.md)
- [Porting to another board](docs/porting.md)
- [Verification](docs/verification.md)
- [Roadmap](docs/roadmap.md)
- [FAQ](docs/faq.md)

Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).

The startup file in `sw/common/crt0.s` originates from Segger Embedded Studio and
keeps its original copyright header.
