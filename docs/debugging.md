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
