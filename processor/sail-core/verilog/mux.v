// 2 to 1 multiplexer.

module Mux2to1(
		input	 select,
		input [31:0] input0,
		input [31:0] input1,
		output [31:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule

module Mux2to1_11bit(
		input	 select,
		input [10:0] input0,
		input [10:0] input1,
		output [10:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule

module Mux2to1_9bit(
		input	 select,
		input [8:0] input0,
		input [8:0] input1,
		output [8:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule

module Mux2to1_5bit(
		input	 select,
		input [4:0] input0,
		input [4:0] input1,
		output [4:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule
