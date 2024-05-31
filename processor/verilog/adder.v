// The DSP block parameters are configured according to "add_sub_32_bypassed_unsigned".
// See SBTICETechnologyLibrary201701.pdf, page 142.

// `define DSP_ADDER_ENABLE

`ifndef DSP_ADDER_ENABLE
module Adder(
		input					clk,
		input [31:0]		input1,
		input [31:0]		input2,
		output [31:0]	out,
	);
	assign out = input1 + input2;
endmodule
module Subtractor(
		input					clk,
		input [31:0]		input1,
		input [31:0]		input2,
		output [31:0]	out,
	);
	assign out = input1 - input2;
endmodule

`else

module Adder(
		input					clk,
		input [31:0]		input1,
		input [31:0]		input2,
		output [31:0]	out,
	);

	SB_MAC16 dsp_block(
		.C(input1[31:16]),
		.D(input1[15:0]),
		.A(input2[31:16]),
		.B(input2[15:0]),
		.O(out),
		.CLK(clk),
		.IRSTTOP(1'b0),
		.IRSTBOT(1'b0),
		.ORSTTOP(1'b0),
		.ORSTBOT(1'b0),
		.AHOLD(1'b0), // All 0 for loading
		.BHOLD(1'b0),
		.CHOLD(1'b0),
		.DHOLD(1'b0),
		.OHOLDTOP(1'b0),
		.OHOLDBOT(1'b0),
		.OLOADTOP(1'b0),
		.OLOADBOT(1'b0),
		.ADDSUBTOP(1'b0), // 0 = add
		.ADDSUBBOT(1'b0), // 0 = add
		.CO(),
		.CI(1'b0),
		.ACCUMCI(1'b0), // Cascaded accumulator carry input
		.ACCUMCO(),
		.SIGNEXTIN(1'b0),
		.SIGNEXTOUT()
	);

	defparam dsp_block.NEG_TRIGGER = 1'b0; // Rising edge
	defparam dsp_block.C_REG = 1'b0;
	defparam dsp_block.A_REG = 1'b0;
	defparam dsp_block.B_REG = 1'b0;
	defparam dsp_block.D_REG = 1'b0;

	defparam dsp_block.TOP_8x8_MULT_REG = 1'b0;
	defparam dsp_block.BOT_8x8_MULT_REG = 1'b0;
	defparam dsp_block.PIPELINE_16x16_MULT_REG1 = 1'b0;
	defparam dsp_block.PIPELINE_16x16_MULT_REG2 = 1'b0;

	defparam dsp_block.TOPOUTPUT_SELECT = 2'b00;
	defparam dsp_block.TOPADDSUB_LOWERINPUT = 2'b00; // Input A
	defparam dsp_block.TOPADDSUB_UPPERINPUT = 1'b1; // Input C
	defparam dsp_block.TOPADDSUB_CARRYSELECT = 2'b10; // Cascade ACCUMOUT from lower adder/subtractor.
	defparam dsp_block.BOTOUTPUT_SELECT = 2'b00;
	defparam dsp_block.BOTADDSUB_LOWERINPUT = 2'b00; // Input B
	defparam dsp_block.BOTADDSUB_UPPERINPUT = 1'b1; // Input D
	defparam dsp_block.BOTADDSUB_CARRYSELECT = 2'b00; // Constant 0
	defparam dsp_block.MODE_8x8 = 1'b1;

	defparam dsp_block.A_SIGNED = 1'b0;
	defparam dsp_block.B_SIGNED = 1'b0;
endmodule


module Subtractor(
		input					clk,
		input [31:0]		input1,
		input [31:0]		input2,
		output [31:0]	out,
	);

	SB_MAC16 dsp_block(
		.C(input1[31:16]),
		.D(input1[15:0]),
		.A(input2[31:16]),
		.B(input2[15:0]),
		.O(out),
		.CLK(clk),
		.IRSTTOP(1'b0),
		.IRSTBOT(1'b0),
		.ORSTTOP(1'b0),
		.ORSTBOT(1'b0),
		.AHOLD(1'b0), // All 0 for loading
		.BHOLD(1'b0),
		.CHOLD(1'b0),
		.DHOLD(1'b0),
		.OHOLDTOP(1'b0),
		.OHOLDBOT(1'b0),
		.OLOADTOP(1'b0),
		.OLOADBOT(1'b0),
		.ADDSUBTOP(1'b1), // 1 = subtract
		.ADDSUBBOT(1'b1), // 1 = subtract
		.CO(),
		.CI(1'b0),
		.ACCUMCI(1'b0),
		.ACCUMCO(),
		.SIGNEXTIN(1'b0),
		.SIGNEXTOUT()
	);

	// Exactly the same parameters as the adder.

	defparam dsp_block.NEG_TRIGGER = 1'b0; // Rising edge
	defparam dsp_block.C_REG = 1'b0;
	defparam dsp_block.A_REG = 1'b0;
	defparam dsp_block.B_REG = 1'b0;
	defparam dsp_block.D_REG = 1'b0;

	defparam dsp_block.TOP_8x8_MULT_REG = 1'b0;
	defparam dsp_block.BOT_8x8_MULT_REG = 1'b0;
	defparam dsp_block.PIPELINE_16x16_MULT_REG1 = 1'b0;
	defparam dsp_block.PIPELINE_16x16_MULT_REG2 = 1'b0;

	defparam dsp_block.TOPOUTPUT_SELECT = 2'b00;
	defparam dsp_block.TOPADDSUB_LOWERINPUT = 2'b00; // Input A
	defparam dsp_block.TOPADDSUB_UPPERINPUT = 1'b1; // Input C
	defparam dsp_block.TOPADDSUB_CARRYSELECT = 2'b10; // Cascade ACCUMOUT from lower adder/subtractor.
	defparam dsp_block.BOTOUTPUT_SELECT = 2'b00;
	defparam dsp_block.BOTADDSUB_LOWERINPUT = 2'b00; // Input B
	defparam dsp_block.BOTADDSUB_UPPERINPUT = 1'b1; // Input D
	defparam dsp_block.BOTADDSUB_CARRYSELECT = 2'b00; // Constant 0
	defparam dsp_block.MODE_8x8 = 1'b1;

	defparam dsp_block.A_SIGNED = 1'b0;
	defparam dsp_block.B_SIGNED = 1'b0;
endmodule

`endif // DSP_ADDER_ENABLE