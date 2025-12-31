#ifndef GW5A_UART_H
#define GW5A_UART_H

#include <stdint.h>

/*
 * Configure the baud divisor.  The bit period is `divisor` system clock cycles,
 * so 434 gives 115_207 baud with a 50 MHz clock.
 */
void uart_init(uint16_t divisor);

/* Non-zero while a byte is being shifted out. */
int uart_busy(void);

/* Blocking byte and string output. */
void uart_putc(char c);
void uart_puts(const char *text);

/* Print an unsigned decimal value without pulling in printf. */
void uart_put_u32(uint32_t value);

#endif /* GW5A_UART_H */
