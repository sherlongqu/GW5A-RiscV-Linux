#ifndef GW5A_TIMER_H
#define GW5A_TIMER_H

#include <stdint.h>

/*
 * Configure the prescaler and reset the counter.  With a 50 MHz system clock a
 * prescaler of 49_999 produces a 1 ms tick.
 */
void timer_init(uint16_t prescaler);

/* Clear the counter and the prescaler phase. */
void timer_reset(void);

/*
 * Latch the current counter value and return it.  The four bytes are read from
 * the snapshot register so the value is coherent while the counter runs.
 */
uint32_t timer_snapshot(void);

#endif /* GW5A_TIMER_H */
