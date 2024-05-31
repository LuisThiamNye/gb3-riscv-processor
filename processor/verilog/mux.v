// 2 to 1 multiplexer.
module Mux2to1 #(
		parameter WIDTH = 32
	)(
		input	 select,
		input [WIDTH-1:0] input0,
		input [WIDTH-1:0] input1,
		output [WIDTH-1:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule
