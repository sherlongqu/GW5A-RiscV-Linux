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

## 4. Connect the UART

| Signal | FPGA pin | Adapter |
| ------ | -------- | ------- |
| `tx_p` | `C3` | RXD |
| GND | any GND | GND |

The UART is 3.3 V, 115200 baud, 8 data bits, no parity, one stop bit. Do not
connect a 5 V adapter.

## 5. Debug over JTAG

### J-Link

Use the J-Link connector on the board and the Segger Embedded Studio project. The
RTT terminal shows the same messages as the UART.

### OpenOCD

`vexrv.cfg` configures a 5-bit JTAG instruction register, expected ID
`0x10002FFF` and a 4 MHz adapter clock:

```bash
openocd -f vexrv.cfg
```

In another terminal:

```bash
riscv-none-elf-gdb sw/hello_jlink/Output/Debug/hello_jlink.elf
(gdb) target remote :3333
(gdb) monitor reset halt
(gdb) load
(gdb) continue
```

OpenOCD exposes the RISC-V debug module, so `info registers`, breakpoints and
single stepping work without any special FPGA support.

## Troubleshooting

| Symptom | Likely cause | Fix |
| ------- | ------------ | --- |
| No UART output | bitstream built before `firmware.hex` was updated | rebuild and reprogram |
| Garbled UART | baud divisor does not match the clock | use 434 for 115200 at 50 MHz |
| OpenOCD cannot find the tap | wrong pin mapping or JTAG clock too fast | check `gw5a.cst`, lower `adapter speed` |
| Core halts immediately | `rst` or `debug_rst` held low | check the pull-downs and the board reset |
| Firmware hangs in `timer_snapshot` | timer not configured | call `timer_init()` first |
| Synthesis warns about `firmware.hex` | the image is not next to `bram.v` | keep `hw/rtl/firmware.hex` in place |
