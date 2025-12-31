#include "uart.h"

#include "board.h"

void uart_init(uint16_t divisor)
{
    mmio_write8(UART_REG(0x00), (uint8_t)(divisor & 0xFFu));
    mmio_write8(UART_REG(0x01), (uint8_t)(divisor >> 8));
}

int uart_busy(void)
{
    return mmio_read8(UART_REG(0x03)) != 0;
}

void uart_putc(char c)
{
    while (uart_busy()) {
        /* wait for the shift register to drain */
    }
    mmio_write8(UART_REG(0x02), (uint8_t)c);
}

void uart_puts(const char *text)
{
    while (*text != '\0') {
        uart_putc(*text++);
    }
}

void uart_put_u32(uint32_t value)
{
    char buffer[10];
    uint32_t index = 0;

    if (value == 0u) {
        uart_putc('0');
        return;
    }

    while (value > 0u && index < sizeof(buffer)) {
        buffer[index++] = (char)('0' + (value % 10u));
        value /= 10u;
    }

    while (index > 0u) {
        uart_putc(buffer[--index]);
    }
}
