# Memory map and register reference

## Address decoding

Only address bit 31 selects between the block RAM and the external byte bus.
Within the external bus the low 10 bits (`ext_adr`) are decoded.

| Address range | Device | Access |
| ------------- | ------ | ------ |
| `0x0000_0000 - 0x0000_3FFF` | 16 KiB block RAM | 32-bit, byte enables |
| `0x8000_0000 - 0x8000_0007` | Timer | byte |
| `0x8000_0010 - 0x8000_0013` | UART TX | byte |
| other `0x8000_0000 - 0x8000_03FF` | unmapped | reads return `0x00` |

The external bus does not implement a handshake. The sequence for a read is:

1. The CPU issues the read; the SoC drives `ext_adr` and the peripheral decodes
   it combinationally.
2. The peripheral's `dout` is captured by the SoC while the address is held.
3. The CPU samples `ext_di` on the following cycle.

Because the compiler may merge or reorder two identical loads, the SDK keeps the
two reads separate with a `nop` (`sw/common/board.h`). Always use `mmio_read8()`
and `mmio_write8()` instead of dereferencing the address directly.
