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
 *	Pipeline registers
 */



/* IF/ID pipeline registers
 *
 * [63:32] - 32-bit: instruction read from memory
 * [31:0] - 32-bit: address from program counter
 */
module if_id (clk, data_in, data_out);
	input			clk;
	input [63:0]		data_in;
	output reg[63:0]	data_out;

	/*
	 *	This uses Yosys's support for nonzero initial values:
	 *
	 *		https://github.com/YosysHQ/yosys/commit/0793f1b196df536975a044a4ce53025c81d00c7f
	 *
	 *	Rather than using this simulation construct (`initial`),
	 *	the design should instead use a reset signal going to
	 *	modules in the design.
	 */
	initial begin
		data_out = 64'b0;
	end

	always @(posedge clk) begin
		data_out <= data_in;
	end
endmodule



/* ID/EX pipeline registers
 *
 * [177:166] - 12-bit: bits 31-20 of instruction
 * [165:161] - 5-bit: bits 4-0 of RegB_AddrFwdFlush_mux_out
 * [160:156] - 5-bit: bits 4-0 of RegA_AddrFwdFlush_mux_out
 * [155:151] - 5-bit: bits 11-7 of instruction
 * [150:147] - 4-bit: data mem sign mask
 * [146:140] - 7-bit: ALU control
 * [139:108] - 32-bit: immediate generator output
 * [107:76] - 32-bit: RegB_mux_out
 * [75:44] - 32-bit: RegA_mux_out
 * [43:12] - 32-bit: address from program counter
 * [11:8] - 4-bit: bits 10-7 of control unit mux out
 * [7] - 1-bit: branch prediction
 * [6:0] - 7-bit: bits 6-0 of control unit mux out
 */
module id_ex (clk, data_in, data_out);
	input			clk;
	input [177:0]		data_in;
	output reg[177:0]	data_out;

	/*
	 *	The `initial` statement below uses Yosys's support for nonzero
	 *	initial values:
	 *
	 *		https://github.com/YosysHQ/yosys/commit/0793f1b196df536975a044a4ce53025c81d00c7f
	 *
	 *	Rather than using this simulation construct (`initial`),
	 *	the design should instead use a reset signal going to
	 *	modules in the design and to thereby set the values.
	 */
	initial begin
		data_out = 178'b0;
	end

	always @(posedge clk) begin
		data_out <= data_in;
	end
endmodule



/* EX/MEM pipeline registers
 *
 * [154:143] - 12-bit: bits 31-20 of instruction
 * [142:138] - 5-bit: bits 11-7 of instruction
 * [137:106] - 32-bit: wb_fw2_mux_out
 * [105:74] - 32-bit: lui_result
 * [73] - 1-bit: ALU branch enable
 * [72:41] - 32-bit: Address adder sum
 * [40:9] - 32-bit: address from program counter
 * [8] - 1-bit: bit7 of control unit mux out
 * [7] - 1-bit: branch prediction
 * [6:0] - 7-bit: bits 6-0 of control unit mux out
 */
module ex_mem (clk, data_in, data_out);
	input			clk;
	input [154:0]		data_in;
	output reg[154:0]	data_out;

	/*
	 *	The `initial` statement below uses Yosys's support for nonzero
	 *	initial values:
	 *
	 *		https://github.com/YosysHQ/yosys/commit/0793f1b196df536975a044a4ce53025c81d00c7f
	 *
	 *	Rather than using this simulation construct (`initial`),
	 *	the design should instead use a reset signal going to
	 *	modules in the design and to thereby set the values.
	 */
	initial begin
		data_out = 155'b0;
	end

	always @(posedge clk) begin
		data_out <= data_in;
	end
endmodule



/* MEM/WB pipeline registers
 *
 * [116:105] - 12-bit: bits 31-20 of instruction
 * [104:100] - 5-bit: bits 11-7 of instruction
 * [99:68] - 32-bit: data_mem_out
 * [67:36] - 32-bit: mem_csrr_mux_out
 * [35:4] - 32-bit: lui_result
 * [3:0] - 4-bit: bits 3-0 of control unit mux out
 */
module mem_wb (clk, data_in, data_out);
	input			clk;
	input [116:0]		data_in;
	output reg[116:0]	data_out;

	/*
	 *	The `initial` statement below uses Yosys's support for nonzero
	 *	initial values:
	 *
	 *		https://github.com/YosysHQ/yosys/commit/0793f1b196df536975a044a4ce53025c81d00c7f
	 *
	 *	Rather than using this simulation construct (`initial`),
	 *	the design should instead use a reset signal going to
	 *	modules in the design and to thereby set the values.
	 */
	initial begin
		data_out = 117'b0;
	end

	always @(posedge clk) begin
		data_out <= data_in;
	end
endmodule
