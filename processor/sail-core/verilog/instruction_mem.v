`include "sail-core/include/defines.v"

module Instruction_Memory(
		input [31:0]		addr,
		input 				clk,
		output /*reg*/ [31:0]	out,
	);

	reg [31:0] instruction_memory[0:`MEMORY_MAX_INSNS-1];

	/*
		According to the "iCE40 SPRAM Usage Guide" (TN1314 Version 1.0), page 5:
			"SB_SPRAM256KA RAM does not support initialization through device configuration."

		The only way to have an initializable memory is to use the Block RAM.
	*/
	initial begin
		$readmemh("verilog/program.hex", instruction_memory);
	end

	// always @(posedge clk) begin
	// 	out <= instruction_memory[addr[`INSN_INDEX_WIDTH+1:2]];
	// end
	assign out = instruction_memory[addr[`INSN_INDEX_WIDTH+1:2]];
endmodule
