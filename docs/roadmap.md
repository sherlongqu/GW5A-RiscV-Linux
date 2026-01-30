# Roadmap

The repository is a bring-up platform, not a Linux port. This page records the
gaps between the current SoC and a design that can boot Linux, in the order they
are likely to be addressed.

## 1. A richer CPU

The checked-in core is RV32EC. Linux requires at least RV32IMA and a privileged
architecture with an MMU. The generator in `scala/GenLAKKA_micro_dbg.scala` can be
extended with:

- the `M` extension for integer multiply/divide,
- the `A` extension for atomics,
- machine/supervisor mode and a CLINT-compatible timer,
- an MMU with Sv32 page tables,
- instruction and data caches.

Each of these changes the resource budget. The debug module already consumes a
large share of the current LUTs, so the next core will need a larger device or a
smaller debug transport.

## 2. Memory

16 KiB of block RAM is enough for bare-metal firmware but not for a kernel. The
next step is an SDRAM or DDR controller with:

- a boot ROM that loads the kernel from SPI flash or an SD card,
- a device tree that describes the memory and the peripherals,
- a cache-coherent path between the CPU and the controller.

## 3. Interrupts and timers

The current timer is polled and the interrupt lines are tied off. A Linux-capable
design needs:

- a platform-level interrupt controller,
- a per-hart timer interrupt (CLINT or ACLINT),
- a software interrupt for inter-processor communication if more than one hart is
  added.

## 4. Console and storage

The UART transmitter is enough for early boot messages. A full port also needs:

- a UART receiver for an interactive console,
- an SPI or SD controller for the root filesystem,
- a DMA engine to keep the CPU out of block transfers.

## 5. Software

The host tooling and the testbenches are already independent of the CPU
configuration. The firmware layer will grow into:

- a bootloader with a device tree,
- a minimal Linux configuration and an initramfs,
- a test harness that boots the kernel in simulation and checks the console
  output.

## Near-term work

The next incremental milestones are deliberately small:

1. Add a UART receiver and an interrupt line.
2. Add a second timer channel and a periodic interrupt.
3. Replace the byte bus with a pipelined interconnect.
4. Add a SPI flash boot loader.
5. Move to an RV32IMA core with an MMU.

Each milestone should come with a self-checking testbench and a short design note,
so the repository stays verifiable as it grows.
