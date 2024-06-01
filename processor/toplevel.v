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


// Top level entity, linking cpu with data and instruction memory.
module top (output [7:0] led);
	reg ENCLKHF		= 1'b1;	// Clock enable
	reg CLKHF_POWERUP	= 1'b1;	// Power up the HFOSC circuit

	// We use the iCE40's hard primitive for the clock source.
	// We can divide by 1, 2, 4, or 8.
	SB_HFOSC #(.CLKHF_DIV("0b10")) OSCInst0 (
		.CLKHFEN(ENCLKHF),
		.CLKHFPU(CLKHF_POWERUP),
		.CLKHF(clk_osc)
	);
	wire clk_osc;

	// SB_PLL40_CORE #(
	// 	.FEEDBACK_PATH("SIMPLE"),
	// 	.DIVF(7'd0), // Multiply by 1
	// 	.DIVR(4'd2), // Divide by 3
	// 	.DIVQ(3'h0),
	// 	.FILTER_RANGE(3'h1),
	// ) PllInst (
	// 	.RESETB(1'b1),
	// 	.BYPASS(1'b0),
	// 	.REFERENCECLK(clk_osc),
	// 	.PLLOUTGLOBAL(clk_main),
	// );
	// wire clk_main; // 16 MHz
	wire clk_main = clk_osc;

	// // Divide the PLL clock by two.
	// SB_DFF divider(
	// 	.C(clk_pll),
	// 	.D(~clk_main),
	// 	.Q(clk_main),
	// );
	// wire clk_main; // ~13 MHz

	wire proc_stalled = dataMem_clk_stall | alu_stall;
	wire clk_proc = proc_stalled ? 1'b1 : clk_main;

	Cpu processor(
		.clk(clk_proc),
		.clk_main(clk_main),
		.proc_stalled(proc_stalled),
		.insnMem_out(insnMem_out),
		.dataMem_out(dataMem_out),

		.insnMem_index(insnMem_index),
		.dataMem_addr(dataMem_addr),
		.dataMem_write_data(dataMem_write_data),
		.dataMem_memwrite(dataMem_memwrite),
		.dataMem_memread(dataMem_memread),
		.dataMem_type_mask(dataMem_type_mask),
		.alu_stall(alu_stall)
	);
	wire [`INSN_INDEX_WIDTH-1:0]	insnMem_index;
	wire [31:0]	dataMem_addr;
	wire [31:0]	dataMem_write_data;
	wire				dataMem_memwrite;
	wire				dataMem_memread;
	wire [3:0]	dataMem_type_mask;
	wire alu_stall;

	Instruction_Memory insnMem( 
		// .clk(clk_proc),
		.insn_index(insnMem_index), 
		.out(insnMem_out),
	);
	wire[31:0]	insnMem_out;

	Data_Memory dataMem(
		.clk(clk_main),
		.proc_stalled(proc_stalled),
		.addr(dataMem_addr),
		.write_data(dataMem_write_data),
		.memwrite(dataMem_memwrite), 
		.memread(dataMem_memread), 
		.type_mask(dataMem_type_mask),

		// Outputs:
		.read_data(dataMem_out),
		.led(led),
		.clk_stall(dataMem_clk_stall),
	);
	wire [31:0]	dataMem_out;
	wire dataMem_clk_stall;

	// wire [7:0] dummy;
	// assign led[0] = !proc_stalled;
	// assign led[1] = dummy[1];
	// assign led[2] = dummy[2];
	// assign led[3] = dummy[3];
	// assign led[4] = dummy[4];
	// assign led[5] = dummy[5];
	// assign led[6] = dummy[6];
	// assign led[7] = dummy[7];

endmodule
