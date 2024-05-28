module Branch_Predictor(
		input		clk,
		input		actual_branch_decision,
		input		branch_decode_sig,
		input		branch_mem_sig,
		input [31:0]	in_addr,
		input [31:0]	offset,

		output [31:0]	branch_addr,
		output				prediction,
	);

	reg [1:0]	s = 2'b00;
	reg branch_mem_sig_reg = 1'b0;

	always @(negedge clk) begin
		branch_mem_sig_reg <= branch_mem_sig;
	end

	/*
		Using this microarchitecture, branches can't occur consecutively
		therefore can use branch_mem_sig as every branch is followed by
		a bubble, so a 0 to 1 transition
	*/
	always @(posedge clk) begin
		if (branch_mem_sig_reg) begin
			s[1] <= (s[1]&s[0]) | (s[0]&actual_branch_decision) | (s[1]&actual_branch_decision);
			s[0] <= (s[1]&(!s[0])) | ((!s[0])&actual_branch_decision) | (s[1]&actual_branch_decision);
		end
	end

	assign branch_addr = in_addr + offset;
	assign prediction = s[1] & branch_decode_sig;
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