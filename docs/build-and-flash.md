# Build, program and debug

## Prerequisites

| Tool | Version | Purpose |
| ---- | ------- | ------- |
| Gowin EDA | 1.9.9 or newer | synthesis, place and route, bitstream |
| Segger Embedded Studio for RISC-V | current release | firmware build, J-Link debug |
| Python | 3.9 or newer | `tools/bin2hex.py` |
| Icarus Verilog | 11 or newer | optional RTL simulation |
| OpenOCD | 0.12 or newer | optional JTAG debug |

The VexRiscv core is generated once and checked in, so neither Java nor sbt is
needed for a normal firmware build.

## 1. Build the bitstream

1. Open `hw/gw5a.gprj` in Gowin EDA.
2. Confirm that the device is `GW5A-LV25MG121N` (GW5A-25A).
3. Run **Synthesis**.
4. Run **Place & Route**.
5. Open **Programmer**, load the generated `.fs` file and program the board.

The project uses `hw/rtl/firmware.hex` as the block-RAM initialization file. If you
change the firmware, regenerate that file and run synthesis again.

## 2. Build the firmware

The firmware is a normal Segger Embedded Studio project:

- `sw/hello_jlink/hello_jlink.emProject` uses RTT for `printf` and J-Link for
  debugging.
- `sw/hello_openocd/hello_openocd.emProject` uses semihosting and OpenOCD.

Both projects compile the shared drivers from `sw/common` and link the startup
file `sw/common/crt0.s`. Build the `Debug` configuration; the linker emits a
`.bin` file.

If you prefer a command-line build, use the Segger `emBuild` command:

```bash
emBuild -config Debug -project sw/hello_jlink/hello_jlink.emProject
```

## 3. Pack the firmware for block RAM

```bash
python3 tools/bin2hex.py sw/hello_jlink/Output/Debug/hello_jlink.bin \
    -o hw/rtl/firmware.hex
```

The tool reverses the bytes of every 32-bit word and writes one word per line.
Use `--check-size` to fail instead of padding when the input is not word aligned,
and `--uppercase` if your workflow expects uppercase hex.

Re-run synthesis and place & route after updating `hw/rtl/firmware.hex`.
