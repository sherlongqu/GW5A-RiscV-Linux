#ifndef GW5A_BOARD_H
#define GW5A_BOARD_H

#include <stdint.h>

/*
 * Byte-bus memory map.  Only the low 10 address bits reach the peripherals;
 * bit 31 selects the external bus instead of the block RAM.
 */
#define TIMER_BASE 0x80000000u
#define UART_BASE  0x80000010u

#define TIMER_REG(offset) (TIMER_BASE + (uint32_t)(offset))
#define UART_REG(offset)  (UART_BASE + (uint32_t)(offset))

/*
 * The external bus has no handshake signals.  The first read places the
 * peripheral address on the bus; the second read samples the returned byte.
 * Keep the two accesses separate so that the compiler cannot merge them.
 */
static inline uint8_t mmio_read8(uint32_t address)
{
    volatile uint8_t *reg = (volatile uint8_t *)(uintptr_t)address;
    (void)*reg;
    __asm__ volatile ("nop");
    return *reg;
}

static inline void mmio_write8(uint32_t address, uint8_t value)
{
    *(volatile uint8_t *)(uintptr_t)address = value;
}

#endif /* GW5A_BOARD_H */
