/*
 * hello_jlink - UART and RTT demo for the GW5A RISC-V SoC.
 *
 * Build with the Segger Embedded Studio project in this directory.  The UART
 * output is available on the tx_p pin at 115200 8N1; the same message is also
 * sent to the J-Link RTT terminal.
 */
#include <stdio.h>

#include "timer.h"
#include "uart.h"

int main(void)
{
    uint32_t second = 0;

    timer_init(49999u); /* 1 ms tick at 50 MHz */
    uart_init(434u);    /* 115200 baud at 50 MHz */

    uart_puts("\r\nGW5A RISC-V SoC\r\n");

    for (;;) {
        while (timer_snapshot() < second * 1000u) {
            /* wait for the next whole second */
        }

        uart_puts("Up Time: ");
        uart_put_u32(second);
        uart_puts(" s\r\n");
        uart_puts("Hello\r\n");

        printf("Up Time: %u s\r\n", (unsigned)second);
        second++;
    }
}
