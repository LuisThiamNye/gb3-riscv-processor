`include "include/defines.v"

module Branch_Predictor #(
		parameter INSN_INDEX_WIDTH = `INSN_INDEX_WIDTH
	)(
		input		clk,

		// From the decode stage:
		input		dc_is_branch,
		input [INSN_INDEX_WIDTH-1:0]	insn_index,
		input [31:0]	imm_offset,

		// From the memory stage:
		input		actual_branch_decision,
		input		mm_is_branch,

		output [INSN_INDEX_WIDTH-1:0]	jump_target_index,
		output				prediction,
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

	reg [1:0]	s = 2'b00;
	reg mm_is_branch_reg = 1'b0;

	always @(negedge clk) begin
		mm_is_branch_reg <= mm_is_branch;
	end

	/*
		Using this microarchitecture, branches can't occur consecutively
		therefore can use mm_is_branch as every branch is followed by
		a bubble, so a 0 to 1 transition
	*/
	always @(posedge clk) begin
		// Update our state based on the result of the last branch.
		if (mm_is_branch_reg) begin
			s[1] <= (s[1]&s[0]) | (s[0]&actual_branch_decision) | (s[1]&actual_branch_decision);
			s[0] <= (s[1]&(!s[0])) | ((!s[0])&actual_branch_decision) | (s[1]&actual_branch_decision);
		end
	end

	assign prediction = s[1] & dc_is_branch;
endmodule


// This module implements the branch resolution, located in MEM stage
module Branch_Decider (
		// is_jump and is_branch are mutually exclusive.
		input 	is_branch, // e.g. BEQ, BNE..
		input 	is_jump, // JAL, JALR
		input 	predicted,
		input 	branch_active, // Whether the branch's required condition was satisfied.
		// Even though branch_active is only ever high when the instruction is flagged as Branch, we still need to consider 'is_branch' which could be zero when the pipeline is being flushed.
		// @Cleanup: Maybe it would be better to zero 'branch_active' as well? That way, we could forget about 'is_branch'.

		output 	o_mispredict, // We predicted the branch would be taken, but it wasn't.
		output 	o_should_branch,
		output 	o_branch_jump_trigger,
	);
	assign	o_should_branch = (is_branch & branch_active);
	assign	o_branch_jump_trigger = ((!predicted) & o_should_branch) | is_jump;
	assign	o_mispredict = (predicted & (!o_should_branch));
endmodule