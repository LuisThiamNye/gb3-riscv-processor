module Program_Counter(
		input clk,
		input 			[31:0]	addr_in,
		output reg 	[31:0]	addr_out,
	);

	initial begin
		addr_out = 32'b0;
	end

	always @(posedge clk) begin
		addr_out <= addr_in;
	end
endmodule

