# VexRiscv generator

`GenLAKKA_micro_dbg.scala` is the SpinalHDL configuration used to produce
`hw/rtl/vexriscv.v`. It is kept in the repository so the CPU configuration is
reviewable even though the generated Verilog is checked in.

## Configuration summary

- RV32EC with compressed instructions
- simple instruction and data buses
- standard RISC-V JTAG debug transport and debug module
- no interrupts, no caches, no MMU

## Regenerating the Verilog

```bash
export VEXRISCV_DIR=/path/to/VexRiscv
./scripts/regenerate_core.sh
```

The script copies this file into the VexRiscv demo package, runs sbt, and copies
the generated `VexRiscv.v` to `hw/rtl/vexriscv.v`. Review the diff and run
`make lint` and `make sim` before committing the result.

The checked-in core was generated with SpinalHDL 1.10.0. Different SpinalHDL or
VexRiscv revisions can change the generated port names, so keep the generator and
the checked-in Verilog in sync.
