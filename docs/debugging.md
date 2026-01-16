# Debugging notes

## JTAG chain

The VexRiscv debug module is exposed directly on the four JTAG pins. The chain has
a single tap:

| Property | Value |
| -------- | ----- |
| IR length | 5 |
| Expected ID | `0x10002FFF` |
| TCK constraint | 10 MHz (100 ns) in `gw5a.sdc` |

`vexrv.cfg` is the minimal OpenOCD configuration:

```tcl
adapter speed 4000
transport select jtag
set _CHIPNAME riscv
jtag newtap $_CHIPNAME cpu -irlen 5 -expected-id 0x10002FFF
set _TARGETNAME $_CHIPNAME.cpu
target create $_TARGETNAME.0 riscv -chain-position $_TARGETNAME
init
halt
```

If the ID does not match, OpenOCD stops with a tap error. Check the pin
constraints and the board wiring before changing the configuration.

## GDB session

```bash
openocd -f vexrv.cfg
```

```bash
riscv-none-elf-gdb sw/hello_jlink/Output/Debug/hello_jlink.elf
(gdb) target remote :3333
(gdb) monitor reset halt
(gdb) load
(gdb) break main
(gdb) continue
```

Useful commands:

| Command | Purpose |
| ------- | ------- |
| `monitor reset halt` | reset the core and stop at the reset vector |
| `monitor reg` | dump the RISC-V register file |
| `x/16wx 0x00000000` | inspect the instruction at the reset vector |
| `x/4bx 0x80000000` | read timer snapshot bytes |
| `set $pc = 0x0` | restart from the reset vector |

## RTT and semihosting

- The J-Link project uses RTT. Open the **Debug Terminal** in Segger Embedded
  Studio and select the RTT channel. RTT does not need a UART connection.
- The OpenOCD project uses semihosting. Start OpenOCD with semihosting enabled
  (`arm semihosting enable` in the OpenOCD console) and keep the GDB session
  attached; semihosting calls block until the debugger services them.

The UART output is independent of both mechanisms, so it is the most reliable
way to see what the firmware is doing.

## First-boot checklist

1. Measure 50 MHz on the clock pin with a scope or logic analyzer.
2. Check that `rst` is low during operation and that `debug_rst` is not stuck.
3. Confirm the bitstream contains the expected `firmware.hex` (the synthesis log
   reports the memory initialization file).
4. Attach OpenOCD and read the reset vector:

   ```text
   (gdb) x/4wx 0x00000000
   0x00000000: 0x00001197 0x66418193 0x00004297 0xff828293
   ```

   These are the first instructions of the prebuilt image. If they differ, the
   block RAM was initialized with the wrong file.

## Common problems

### The core runs but the UART is silent

The most common cause is a stale bitstream. `firmware.hex` is read at synthesis
time, not at run time. Regenerate the hex, re-run synthesis and reprogram.

### The core stops at an unexpected address

Check whether the firmware was built for RV32EC. A binary built for RV32IMAC
uses registers `x16`-`x31` and will not run on this core.

### Timer values do not advance

`timer_init()` writes the prescaler and then resets the counter. If the prescaler
is left at zero the counter advances every clock, which is valid but very fast.
Use `timer_snapshot()` rather than reading the counter bytes directly.

### OpenOCD reports "invalid subcommand" for `reset`

Use `monitor reset halt` from GDB, or `reset halt` in the OpenOCD console. Some
OpenOCD versions require the `riscv` target to be halted before `reset` works.
