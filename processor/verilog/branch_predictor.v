module Branch_Predictor(
		input		clk,

		// From the decode stage:
		input		dc_is_branch,
		input [31:0]	insn_addr,
		input [31:0]	imm_offset,

		// From the memory stage:
		input				actual_branch_decision,
		input				mm_is_branch,
		input [31:0]	mm_insn_addr,

		output [31:0]	branch_addr,
		output				prediction,
	);

	Adder offset_adder(
		.input1(insn_addr),
		.input2(imm_offset),
		.out(branch_addr),
	);

	// We use a 2-bit saturating counter branch predictor.

	parameter BRANCH_BUFFER_WIDTH = 7;
	reg [1:0] branch_buffer [(1<<BRANCH_BUFFER_WIDTH)-1:0];
	`define BB_JUMP_STRONG 	2'b11
	`define BB_JUMP_WEAK 		2'b10
	`define BB_SKIP_WEAK		2'b00
	`define BB_SKIP_STRONG	2'b01

	assign prediction = branch_buffer[insn_addr[(BRANCH_BUFFER_WIDTH-1)+2:2]][1] & dc_is_branch;

	// reg [1:0]	s = 2'b00;
	reg 				prev_mm_is_branch = 1'b0;
	reg 				prev_actual_branch_decision = 1'b0;
	reg [BRANCH_BUFFER_WIDTH-1:0]	prev_mm_branch_buffer_index;

	always @(negedge clk) begin
		prev_mm_is_branch <= mm_is_branch;
		prev_actual_branch_decision <= actual_branch_decision;
		prev_mm_branch_buffer_index <= mm_insn_addr[(BRANCH_BUFFER_WIDTH-1)+2:2];
	end

	/*
		Using this microarchitecture, branches can't occur consecutively
		therefore can use mm_is_branch as every branch is followed by
		a bubble, so a 0 to 1 transition
	*/
	always @(posedge clk) begin
		// Update our state based on the result of the last branch.
		if (prev_mm_is_branch) begin
			// s[1] <= (s[1]&s[0]) | (s[0]&actual_branch_decision) | (s[1]&actual_branch_decision);
			// s[0] <= (s[1]&(!s[0])) | ((!s[0])&actual_branch_decision) | (s[1]&actual_branch_decision);
			case (branch_buffer[prev_mm_branch_buffer_index])
				`BB_JUMP_STRONG: branch_buffer[prev_mm_branch_buffer_index] <= prev_actual_branch_decision ? `BB_JUMP_STRONG : `BB_JUMP_WEAK;
				`BB_JUMP_WEAK: branch_buffer[prev_mm_branch_buffer_index] <= prev_actual_branch_decision ? `BB_JUMP_STRONG : `BB_SKIP_WEAK;
				`BB_SKIP_WEAK: branch_buffer[prev_mm_branch_buffer_index] <= prev_actual_branch_decision ? `BB_JUMP_WEAK : `BB_SKIP_STRONG;
				`BB_SKIP_STRONG: branch_buffer[prev_mm_branch_buffer_index] <= prev_actual_branch_decision ? `BB_SKIP_WEAK : `BB_SKIP_STRONG;
			endcase
		end
	end

	// assign prediction = s[1] & dc_is_branch;
endmodule


// This module implements the branch resolution, located in MEM stage
module Branch_Decider (
		// is_jump and is_branch are mutually exclusive.
		input 	is_branch, // e.g. BEQ, BNE..
		input 	is_jump, // e.g. JAL, JALR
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