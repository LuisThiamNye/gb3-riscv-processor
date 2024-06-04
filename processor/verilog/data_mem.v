`include "include/defines.v"

// This implementation assumes that loads and stores are naturally aligned.
module Data_Memory (
		input				clk,
		input [`DATA_ADDR_WIDTH-1:0]	addr,
		input [31:0]	write_data,
		input				memwrite,
		input				memread,
		input [2:2]	type_mask, // Whether the load is signed (3) and the size of the load/store (2:0).

		output [31:0]	read_data,
		output [7:0]		led,
	);

	// Block memory registers
	reg [31:0] data_block[0:`DATA_BLOCK_N_WORDS-1];

	initial begin
		$readmemh("programs/data.hex", data_block);
	end

	// LED register interfacing with I/O
	reg [7:0] led_reg;
	always @(posedge clk) begin
		if(memwrite && addr == `LED_REG_MEMORY_ADDRESS) begin
			led_reg <= write_data[7:0];
		end
	end
	assign led = led_reg[7:0];

	wire [`DATA_BLOCK_INDEX_WIDTH-1:0] word_index = addr[`DATA_BLOCK_INDEX_WIDTH-1+2:2] - `MEMORY_MAX_INSNS;

	always @(posedge clk) begin
		if (memwrite) begin
			data_block[word_index] <= write_data; // Only support SW
		end else if(memread) begin
			addr_buf_byte_offset <= addr[1:0];
			type_mask_buf <= type_mask;
			word_buf <= data_block[word_index];
		end
	end

	reg [2:2] 	type_mask_buf; // Sign and size
	reg [1:0] 	addr_buf_byte_offset;

	reg [31:0] word_buf; // Memory is read into this address.
	wire [7:0] buf3 = word_buf[31:24];
	wire [7:0] buf2 = word_buf[23:16];
	wire [7:0] buf1 = word_buf[15:8];
	wire [7:0] buf0 = word_buf[7:0];
	
	// We don't support LB, but do support LBU
	wire [31:0] hi_byte_result = addr_buf_byte_offset[0] ? {24'b0, buf3} : {24'b0, buf2};
	wire [31:0] lo_byte_result = addr_buf_byte_offset[0] ? {24'b0, buf1} : {24'b0, buf0};
	wire [31:0] byte_result = addr_buf_byte_offset[1] ? hi_byte_result : lo_byte_result;

	// We don't support LH and LHU, so this is always LW or LBU
	assign read_data = type_mask_buf[2] ? {buf3, buf2, buf1, buf0} : byte_result;

endmodule

module Type_Mask_Generator(
		input [2:0]	func3, // Bit 2 is high to indicate an unsigned operation; Bits 1 and 0 indicate the width.
		output [2:2]	type_mask, // Signed? + Word?(else Byte)
	);

	/*
		sign - for LBU and LHU the sign bit is 0, indicating read data should be zero extended, otherwise sign extended
		mask - for determining if the load/store operation is on word, halfword or byte
	*/

	assign type_mask = {func3[1]};
endmodule
