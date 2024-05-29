module Branch_Predictor(
		input		clk,

		// From the decode stage:
		input		dc_is_branch,
		input [31:0]	insn_addr,
		input [31:0]	imm_offset,

		// From the memory stage:
		input		actual_branch_decision,
		input		mm_is_branch,

		output [31:0]	branch_addr,
		output				prediction,
	);

	// reg [1:0]	s = 2'b00;
	// reg mm_is_branch_reg = 1'b0; // Has one cycle of lag.

	// always @(negedge clk) begin
	// 	mm_is_branch_reg <= mm_is_branch;
	// end

	/*
		Using this microarchitecture, branches can't occur consecutively
		therefore can use mm_is_branch as every branch is followed by
		a bubble, so a 0 to 1 transition
	*/
	// always @(posedge clk) begin
	// 	if (mm_is_branch_reg) begin
	// 		s[1] <= (s[1]&s[0]) | (s[0]&actual_branch_decision) | (s[1]&actual_branch_decision);
	// 		s[0] <= (s[1]&(!s[0])) | ((!s[0])&actual_branch_decision) | (s[1]&actual_branch_decision);
	// 	end
	// end

	Adder offset_adder(
		.input1(insn_addr),
		.input2(imm_offset),
		.out(branch_addr),
	);
	// assign prediction = s[1] & dc_is_branch;
	assign prediction = dc_is_branch;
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