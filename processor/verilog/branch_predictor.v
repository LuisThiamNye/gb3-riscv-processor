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
		if (mm_is_branch) begin
			s[1] <= (s[1]&s[0]) | (s[0]&actual_branch_decision) | (s[1]&actual_branch_decision);
			s[0] <= (s[1]&(!s[0])) | ((!s[0])&actual_branch_decision) | (s[1]&actual_branch_decision);
		end
	end

	Adder offset_adder(
		.input1(insn_addr),
		.input2(imm_offset),
		.out(branch_addr),
	);
	assign prediction = s[1] & dc_is_branch;
endmodule


// This module implements the branch resolution, located in MEM stage
module Branch_Decider (
		input 	Branch,
		input 	Predicted,
		input 	Branch_Enable,
		input 	Jump,
		output 	Mispredict,
		output 	Decision,
		output 	Branch_Jump_Trigger,
	);
	assign	Branch_Jump_Trigger	= ((!Predicted) & (Branch & Branch_Enable)) | Jump;
	assign	Decision		= (Branch & Branch_Enable);
	assign	Mispredict		= (Predicted & (!(Branch & Branch_Enable)));
endmodule