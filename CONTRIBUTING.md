# Contributing

## Development setup

The host-side tests and the RTL simulation need only Python 3.9+ and Icarus
Verilog 11+:

```bash
make check
```

Building a bitstream needs Gowin EDA, and building the firmware needs Segger
Embedded Studio for RISC-V. Neither is required to work on the RTL, the drivers
or the host tools.

## Repository conventions

- Keep RTL in Verilog-2001. Use `` `default_nettype none`` in hand-written
  modules and restore it at the end of the file.
- Use four spaces for Verilog and C, two spaces for Python and Markdown.
- Write comments and documentation in English.
- Do not edit `hw/rtl/vexriscv.v`; regenerate it from
  `scala/GenLAKKA_micro_dbg.scala`.
- Keep the register map in `docs/memory-map.md` in sync with the RTL.
- Every new peripheral needs a self-checking testbench under `hw/sim/`.

## Commit messages

Use Conventional Commits:

```text
feat(hw): add a second timer channel
fix(sw): wait for the UART before writing
docs: describe the boot sequence
test(hw): cover the timer prescaler
build: add a lint target
chore: ignore editor backups
```

Keep the subject under 72 characters and use the body to explain the reason for
the change, not just the mechanics.

## Pull request checklist

- `make check` passes.
- The register map and the README are updated when behaviour changes.
- New RTL is covered by a testbench.
- Generated files are regenerated with the documented script, not edited by
  hand.
- The change is focused; unrelated formatting cleanups belong in a separate
  commit.

## Reporting issues

Include the board, the Gowin EDA version, the firmware revision, the exact
command that failed, and the UART or debugger output. A logic analyser capture of
the JTAG or UART pins is very helpful for hardware issues.
