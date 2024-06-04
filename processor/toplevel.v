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
	SB_HFOSC #(.CLKHF_DIV("0b01")) OSCInst0 (
		.CLKHFEN(ENCLKHF),
		.CLKHFPU(CLKHF_POWERUP),
		.CLKHF(clk_main)
	);
	// wire clk_osc;

	// // Parameters can be generated with the `icepll` command.
	// SB_PLL40_CORE #(
	// 	.PLLOUT_SELECT("GENCLK"), // Output the internally generated frequency without any phase shift.
	// 	.FEEDBACK_PATH("SIMPLE"),
	// 	.DIVR(4'b0010),
	// 	.DIVF(7'b0101110),
	// 	.DIVQ(3'b101),
	// 	.FILTER_RANGE(3'b001),
	// 	.ENABLE_ICEGATE(0), // Power-down control functionality.
	// ) pll_instance (
	// 	.REFERENCECLK(clk_osc),
	// 	.RESETB(1'b1), // Active low.
	// 	.BYPASS(1'b0),

	// 	// Outputs:
	// 	// .LOCK(pll_lock), // Indicates that the PLL has achived the frequency with good phase lock.
	// 	.PLLOUTCORE(clk_main), // Not valid nor stable until LOCK remains high.
	// );
	wire clk_main; // 23.5 MHz

	Cpu processor(
		.clk(clk_main),
		.insnMem_out(insnMem_out),
		.dataMem_out(dataMem_out),

		.insnMem_index(insnMem_index),
		.dataMem_addr(dataMem_addr),
		.dataMem_write_data(dataMem_write_data),
		.dataMem_memwrite(dataMem_memwrite),
		.dataMem_memread(dataMem_memread),
		.dataMem_type_mask(dataMem_type_mask)
	);
	wire [`INSN_INDEX_WIDTH-1:0]	insnMem_index;
	wire [`DATA_ADDR_WIDTH-1:0]	dataMem_addr;
	wire [31:0]	dataMem_write_data;
	wire				dataMem_memwrite;
	wire				dataMem_memread;
	wire [2:2]	dataMem_type_mask;

	Instruction_Memory insnMem( 
		.clk(clk_main),
		.insn_index(insnMem_index), 
		.out(insnMem_out),
	);
	wire[31:2]	insnMem_out;

	Data_Memory dataMem(
		.clk(clk_main),
		.addr(dataMem_addr),
		.write_data(dataMem_write_data),
		.memwrite(dataMem_memwrite), 
		.memread(dataMem_memread), 
		.type_mask(dataMem_type_mask),

		// Outputs:
		.read_data(dataMem_out),
		.led(led),
	);
	wire [31:0]	dataMem_out;

endmodule
