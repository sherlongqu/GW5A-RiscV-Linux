# Porting to another board

The design is intentionally parameter-light, but a new board usually requires
changes in four places: the device, the pins, the clock and the firmware baud
rate.

## 1. Change the device

Edit `hw/gw5a.gprj`:

```xml
<Device name="GW5A-25A" pn="GW5A-LV25MG121NC1/I0">gw5a25a-002</Device>
```

Use the exact part number reported by Gowin EDA. Then update the pin constraints
in `hw/constraints/gw5a.cst`; pin names are board-specific and are not derived
from the RTL.

## 2. Change the pins

`hw/constraints/gw5a.cst` maps the top-level ports:

```text
IO_LOC "clk" E2;
IO_LOC "rst" H11;
IO_LOC "debug_rst" H10;
IO_LOC "tx_p" C3;
IO_LOC "jtag_tms" J5;
IO_LOC "jtag_tdi" G8;
IO_LOC "jtag_tdo" H7;
IO_LOC "jtag_tck" G5;
```

Keep the `IO_PORT` properties consistent with the bank voltage of the new board.
The UART and JTAG pins are 3.3 V in the reference design.

## 3. Change the clock

The constraints assume a 50 MHz input:

```tcl
create_clock -name clk -period 20 -waveform {0 10} [get_ports {clk}]
```

For a different frequency:

1. Update the period in `hw/constraints/gw5a.sdc`.
2. Recompute the timer prescaler: `prescaler = f_clk / 1000 - 1`.
3. Recompute the UART divisor: `divisor = f_clk / baud`.
4. Update the defaults in `sw/hello_jlink/src/main.c` and
   `sw/hello_openocd/src/main.c`.

For example, a 27 MHz clock gives a 1 ms prescaler of 26,999 and a 115200 baud
divisor of 234 (actual 115,384 baud, +0.16 %).

## 4. Regenerate the core (optional)

`hw/rtl/vexriscv.v` is generated from `scala/GenLAKKA_micro_dbg.scala`. Only
regenerate it when changing the CPU configuration, for example to add the `M`
extension or an interrupt controller.

Prerequisites:

- A VexRiscv checkout with its submodules.
- JDK 11 or newer and sbt.

Steps:

```bash
export VEXRISCV_DIR=/path/to/VexRiscv
./scripts/regenerate_core.sh
```

The script copies the generator into the VexRiscv demo package, runs
`GenLAKKA_micro_dbg`, and copies the resulting Verilog to `hw/rtl/vexriscv.v`.
Review the diff and re-run `make lint` and `make sim` before committing.

The current generator sets `rv32e = true`, `compressedGen = true` and
`withPrivilegedDebug = true`. Adding `M` or `A` support increases the LUT count
noticeably, which is why the checked-in configuration stays at RV32EC.

## 5. Add a peripheral

The byte bus is easy to extend:

1. Add the module under `hw/rtl/`, with `clk`, `rst`, `adr`, `din`, `dout` and
   `wr_en` ports, following `timer.v` or `uart_tx.v`.
2. Decode a free address range in `top.v`:

   ```verilog
   wire gpio_sel = (ext_adr >= 10'h020) && (ext_adr <= 10'h023);
   wire gpio_we  = ext_oe && gpio_sel;
   ```

3. Add the read byte to the `ext_di` multiplexer.
4. Instantiate the module and connect `ext_adr`, `ext_do`, `ext_oe`.
5. Add a register description to `docs/memory-map.md`.
6. Add a self-checking testbench under `hw/sim/` and a `make sim` target.

Keep the byte-bus contract: combinational `dout`, one-cycle read latency, and no
side effects on read.

## 6. Move to a Linux-capable core

RV32EC cannot run Linux: it lacks the `M` and `A` extensions, a privileged
architecture with an MMU, and enough memory. A practical path is:

1. Switch the generator to RV32IMA with an MMU and caches.
2. Replace the simple bus with a pipelined interconnect.
3. Add an SDRAM or DDR controller and a boot ROM.
4. Add an interrupt controller and a timer with a CLINT-like interface.
5. Port a device tree and a minimal Linux configuration.

The current UART and timer register layouts are deliberately simple so they can
be reused as early-console and clock sources during that transition.
