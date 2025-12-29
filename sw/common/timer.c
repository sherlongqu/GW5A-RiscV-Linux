#include "timer.h"

#include "board.h"

void timer_init(uint16_t prescaler)
{
    mmio_write8(TIMER_REG(0x06), (uint8_t)(prescaler & 0xFFu));
    mmio_write8(TIMER_REG(0x07), (uint8_t)(prescaler >> 8));
    timer_reset();
}

void timer_reset(void)
{
    mmio_write8(TIMER_REG(0x04), 0x01u);
}

uint32_t timer_snapshot(void)
{
    uint32_t value = 0;

    mmio_write8(TIMER_REG(0x05), 0x01u);

    value |= (uint32_t)mmio_read8(TIMER_REG(0x00)) << 0;
    value |= (uint32_t)mmio_read8(TIMER_REG(0x01)) << 8;
    value |= (uint32_t)mmio_read8(TIMER_REG(0x02)) << 16;
    value |= (uint32_t)mmio_read8(TIMER_REG(0x03)) << 24;

    return value;
}
