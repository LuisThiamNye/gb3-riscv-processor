#include "common.h"

void run_test(void);

#define DBG_REG_ADDR   ((u32*)0x2000)

int main(void) {
	volatile u32 *debug_pins_register = DBG_REG_ADDR;
	*debug_pins_register = DBG_PINS;

	run_test();

	for (int i = 0; i < SPIN_DELAY; i ++) {*debug_pins_register ^= DBG_LED;}
	return 0;
}
