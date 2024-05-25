/*
	Authored 2018-2019, Ryan Voo.

	All rights reserved.
	Redistribution and use in source and binary forms, with or without
	modification, are permitted provided that the following conditions
	are met:

	*	Redistributions of source code must retain the above
		copyright notice, this list of conditions and the following
		disclaimer.

	*	Redistributions in binary form must reproduce the above
		copyright notice, this list of conditions and the following
		disclaimer in the documentation and/or other materials
		provided with the distribution.

	*	Neither the name of the author nor the names of its
		contributors may be used to endorse or promote products
		derived from this software without specific prior written
		permission.

	THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
	"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
	LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS
	FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE
	COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
	INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING,
	BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
	LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
	CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
	LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN
	ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
	POSSIBILITY OF SUCH DAMAGE.
*/



/*
 *	Description:
 *
 *		This module implements an adder for use by the branch unit
 *		and program counter increment among other things.
 */



module adder(input1, input2, out, clk, enable);
	input [31:0]	input1;
	input [31:0]	input2;
	input			clk;
	input 		enable;
	output [31:0]	out;

	SB_MAC16 dsp_adder(
		.A(input1[31:16]), // TODO is this right?
		.B(input1[15:0]),
		.C(input2[31:16]),
		.D(input2[15:0]),
		.O(out),
		.CLK(clk),
		.CE(enable),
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

	// add_sub_32_bypassed_unsigned as in SBTICETechnologyLibrary201701.pdf, page 142

	defparam dsp_adder.NEG_TRIGGER = 1'b0; // Rising edge
	defparam dsp_adder.C_REG = 1'b0;
	defparam dsp_adder.A_REG = 1'b0;
	defparam dsp_adder.B_REG = 1'b0;
	defparam dsp_adder.D_REG = 1'b0;

	defparam dsp_adder.TOP_8x8_MULT_REG = 1'b0;
	defparam dsp_adder.BOT_8x8_MULT_REG = 1'b0;
	defparam dsp_adder.PIPELINE_16x16_MULT_REG1 = 1'b0;
	defparam dsp_adder.PIPELINE_16x16_MULT_REG2 = 1'b0;

	defparam dsp_adder.TOPOUTPUT_SELECT = 2'b00;
	defparam dsp_adder.TOPADDSUB_LOWERINPUT = 2'b00; // Input A
	defparam dsp_adder.TOPADDSUB_UPPERINPUT = 1'b1; // Input C
	defparam dsp_adder.TOPADDSUB_CARRYSELECT = 2'b10; // Cascade ACCUMOUT.
	defparam dsp_adder.BOTOUTPUT_SELECT = 2'b00;
	defparam dsp_adder.BOTADDSUB_LOWERINPUT = 2'b00; // Input B
	defparam dsp_adder.BOTADDSUB_UPPERINPUT = 1'b1; // Input D
	defparam dsp_adder.BOTADDSUB_CARRYSELECT = 2'b00; // Constant 0
	defparam dsp_adder.MODE_8x8 = 1'b1;

	defparam dsp_adder.A_SIGNED = 1'b0;
	defparam dsp_adder.B_SIGNED = 1'b0;
endmodule


module difference(input1, input2, out, clk, enable);
	input [31:0]	input1;
	input [31:0]	input2;
	input			clk;
	input			enable;
	output [31:0]	out;

	SB_MAC16 dsp_difference(
        .A(input1[31:16]),
        .B(input1[15:0]),
        .C(input2[31:16]),
        .D(input2[15:0]),
        .O(out),
        .CLK(clk),
        .CE(enable),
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

	defparam dsp_difference.NEG_TRIGGER = 1'b0; // Rising edge
	defparam dsp_difference.C_REG = 1'b0;
	defparam dsp_difference.A_REG = 1'b0;
	defparam dsp_difference.B_REG = 1'b0;
	defparam dsp_difference.D_REG = 1'b0;

	defparam dsp_difference.TOP_8x8_MULT_REG = 1'b0;
	defparam dsp_difference.BOT_8x8_MULT_REG = 1'b0;
	defparam dsp_difference.PIPELINE_16x16_MULT_REG1 = 1'b0;
	defparam dsp_difference.PIPELINE_16x16_MULT_REG2 = 1'b0;

	defparam dsp_difference.TOPOUTPUT_SELECT = 2'b00;
	defparam dsp_difference.TOPADDSUB_LOWERINPUT = 2'b00; // Input A
	defparam dsp_difference.TOPADDSUB_UPPERINPUT = 1'b1; // Input C
	defparam dsp_difference.TOPADDSUB_CARRYSELECT = 2'b10; // Cascade ACCUMOUT.
	defparam dsp_difference.BOTOUTPUT_SELECT = 2'b00;
	defparam dsp_difference.BOTADDSUB_LOWERINPUT = 2'b00; // Input B
	defparam dsp_difference.BOTADDSUB_UPPERINPUT = 1'b1; // Input D
	defparam dsp_difference.BOTADDSUB_CARRYSELECT = 2'b00; // Constant 0
	defparam dsp_difference.MODE_8x8 = 1'b1;

	defparam dsp_difference.A_SIGNED = 1'b0;
	defparam dsp_difference.B_SIGNED = 1'b0;
endmodule