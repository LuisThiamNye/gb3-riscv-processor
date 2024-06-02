module Forwarding_Unit(
		input [4:0]	rs1,
		input [4:0]	rs2,
		input [4:0]	mem_rd_index, // mem_ refers to the MEM stage.
		input [4:0]	wb_rd_index, // wb_ refers to the WB stage.
		input				mem_cu_RegWrite,
		input				wb_cu_RegWrite,

		output		mem_fwd1,
		output		mem_fwd2,
		output		wb_fwd1,
		output		wb_fwd2,
	);

	// mem_fwdX and wb_fwdX cannot both be 1 at the same time.

	// If data hazard detected, assign RegWrite to decide if result MEM or WB stage should be rerouted to ALU input.
	assign mem_fwd1 = mem_rd_index == rs1 && mem_cu_RegWrite;
	assign mem_fwd2 = mem_rd_index == rs2 && mem_cu_RegWrite;

	// From wb stage.
	assign wb_fwd1 = wb_rd_index == rs1 && wb_rd_index != mem_rd_index && wb_cu_RegWrite;
	assign wb_fwd2 = wb_rd_index == rs2 && wb_rd_index != mem_rd_index && wb_cu_RegWrite;

endmodule
