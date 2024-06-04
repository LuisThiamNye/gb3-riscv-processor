`include "include/defines.v"

module Branch_Predictor #(
		parameter INSN_INDEX_WIDTH = `INSN_INDEX_WIDTH
	)(
		input		clk,

		// From the decode stage:
		input [INSN_INDEX_WIDTH-1:0]	insn_index,
		input [31:0]	imm_offset,

		output [INSN_INDEX_WIDTH-1:0]	jump_target_index,
	);

	// Adder offset_adder(
	// 	.clk(clk),
	// 	.input1({(32-INSN_INDEX_WIDTH)'b0, insn_index}),
	// 	.input2({(32-INSN_INDEX_WIDTH)'b0, imm_offset[INSN_INDEX_WIDTH-1+2:2]}),
	// 	.out(jump_target_index_32),
	// );
	// wire [31:0] jump_target_index_32;
	// assign jump_target_index = jump_target_index_32[INSN_INDEX_WIDTH-1:0];
	assign jump_target_index = insn_index + imm_offset[INSN_INDEX_WIDTH-1+2:2]; // @NonDSPAdd: Could use a 16-bit DSP adder, but we need to consider the timing of clock signals.
endmodule


// This module implements the branch resolution, located in MEM stage
module Branch_Decider (
		// is_jump and is_branch are mutually exclusive.
		input 	is_branch, // e.g. BEQ, BNE..
		input 	is_jump, // JAL, JALR
		input 	branch_active, // Whether the branch's required condition was satisfied.
		// Even though branch_active is only ever high when the instruction is flagged as Branch, we still need to consider 'is_branch' which could be zero when the pipeline is being flushed.
		// @Cleanup: Maybe it would be better to zero 'branch_active' as well? That way, we could forget about 'is_branch'.

		output 	o_branch_jump_trigger,
	);
	wire	o_should_branch = (is_branch & branch_active);
	assign	o_branch_jump_trigger = (o_should_branch) | is_jump;
endmodule