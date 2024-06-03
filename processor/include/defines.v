`define DSP_ADDER_ENABLE

`define INSN_INDEX_WIDTH  10
`define MEMORY_MAX_INSNS  (2**10)

// 255 words of data section + additional memory for the stack?
`define DATA_BLOCK_N_WORDS  1024
`define DATA_BLOCK_INDEX_WIDTH  10 // 2**10 = 1024
`define DATA_ADDR_WIDTH  14 // 2**14 = 16384

`define LED_REG_MEMORY_ADDRESS  (`DATA_ADDR_WIDTH)'h2000

`define CONTROL_UNIT_FLAGS_X \
	`X(RegWrite) \
	`X(MemStore) \
	`X(MemLoad) \
	`X(Branch) \
	`X(AluImmediateOperand) \
	`X(Jump) \
	`X(Jalr) \
	`X(Lui) \
	`X(Auipc)