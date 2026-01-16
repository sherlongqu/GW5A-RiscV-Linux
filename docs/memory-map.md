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

## Timer

Base address: `0x8000_0000`.

| Offset | Access | Name | Description |
| ------ | ------ | ---- | ----------- |
| `0x00` | read | `SNAPSHOT0` | snapshot bits `7:0` |
| `0x01` | read | `SNAPSHOT1` | snapshot bits `15:8` |
| `0x02` | read | `SNAPSHOT2` | snapshot bits `23:16` |
| `0x03` | read | `SNAPSHOT3` | snapshot bits `31:24` |
| `0x04` | write | `CTRL` | any write resets the counter and prescaler phase |
| `0x05` | write | `LATCH` | any write latches the counter into the snapshot |
| `0x06` | write | `PRESCALER_L` | prescaler bits `7:0` |
| `0x07` | write | `PRESCALER_H` | prescaler bits `15:8` |

The counter advances once every `prescaler + 1` system clock cycles. Reads always
return the snapshot register, so the four bytes stay coherent.

C example:

```c
#include "timer.h"

timer_init(49999);          /* 1 ms tick at 50 MHz */
uint32_t now = timer_snapshot();
```

## UART

Base address: `0x8000_0010`.

| Offset | Access | Name | Description |
| ------ | ------ | ---- | ----------- |
| `0x00` | write | `DIV_L` | baud divisor bits `7:0` |
| `0x01` | write | `DIV_H` | baud divisor bits `15:8` |
| `0x02` | write | `TXDATA` | byte to transmit; ignored while busy |
| `0x03` | read | `STATUS` | bit 0: transmitter busy |

The bit period is `divisor` clock cycles. Common values for a 50 MHz clock:

| Baud | Divisor | Actual baud | Error |
| ---- | ------- | ----------- | ----- |
| 9600 | 5208 | 9,600.6 | +0.006 % |
| 57600 | 868 | 57,603.7 | +0.006 % |
| 115200 | 434 | 115,207.4 | +0.006 % |

C example:

```c
#include "uart.h"

uart_init(434);             /* 115200 baud at 50 MHz */
uart_puts("hello\r\n");
uart_put_u32(1234);
```

## Block RAM initialization

`hw/rtl/bram.v` initializes the array from a `$readmemh` file. The file contains
one 32-bit word per line, most significant byte first as text. Because the
firmware `.bin` is little-endian, the byte order inside every word must be
reversed. `tools/bin2hex.py` performs that step:

```bash
python3 tools/bin2hex.py firmware.bin -o hw/rtl/firmware.hex
```

The first line of a typical image is `00001197`, which is the little-endian
encoding of the instruction `auipc x3, 0x1`.
