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
