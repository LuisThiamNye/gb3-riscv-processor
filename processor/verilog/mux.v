// 2 to 1 multiplexer.

module Mux2to1(
		input	 select,
		input [31:0] input0,
		input [31:0] input1,
		output [31:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule

module Mux2to1_10bit(
		input	 select,
		input [9:0] input0,
		input [9:0] input1,
		output [9:0] out,
	);
	assign out = (select) ? input1 : input0;
endmodule

module Mux2to1_8bit(
		input	 select,
		input [7:0] input0,
		input [7:0] input1,
		output [7:0] out,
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
