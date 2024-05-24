#include "entry_point.h"

#define DBG_REG_ADDR   ((u32*)0x2000)

void led_panic(void) {
	volatile u32 *debug_pins_register = DBG_REG_ADDR;
	*debug_pins_register = 0xff;

	while (1){
		*debug_pins_register ^= DBG_LED;
		for (int j = 0; j < SPIN_DELAY/2; j++) {}
	}
}

#define abs(x) (x >= 0 ? x : -x)

#define STB_DIVIDE_TEST
#define STB_DIVIDE_IMPLEMENTATION
#include "../third_party/stb_divide.h"

void run_test() {
	for (int i = 0; i < 200; i++) {
		s32 err = stb_main();
		if (err) led_panic();
	}
}